import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/repositories/catalog_repository.dart';
import '../data/repositories/download_repository.dart';
import '../data/repositories/file_download_repository.dart';
import '../data/repositories/firebase_session_repository.dart';
import '../data/repositories/firebase_sync_repository.dart';
import '../data/repositories/history_repository.dart';
import '../data/repositories/in_memory_history_repository.dart';
import '../data/repositories/in_memory_library_repository.dart';
import '../data/repositories/in_memory_session_repository.dart';
import '../data/repositories/in_memory_settings_repository.dart';
import '../data/repositories/in_memory_sync_repository.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/playback_repository.dart';
import '../data/repositories/sample_catalog_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/simulated_download_repository.dart';
import '../data/repositories/sync_repository.dart';
import '../data/repositories/youtube_catalog_repository.dart';
import '../data/services/firebase/firebase_auth_client.dart';
import '../data/services/firebase/firebase_project.dart';
import '../data/services/firebase/firestore_library.dart';
import '../data/services/json_models.dart';
import '../data/services/json_store.dart';
import '../data/services/just_audio_engine.dart';
import '../data/services/network_monitor.dart';
import '../data/services/newpipe_stream_resolver.dart';
import '../data/services/resuming_audio_reader.dart';
import '../data/services/sample_catalog.dart';
import '../data/services/simulated_audio_engine.dart';
import '../data/services/youtube_music/innertube_client.dart';
import '../domain/models/library.dart';
import '../domain/models/playback_state.dart';
import '../domain/models/session.dart';
import '../domain/models/settings.dart';
import '../launcher_widget/launcher_widget.dart';
import '../media_session/media_session.dart';

/// Everything the UI is built on. This is the only file that decides which
/// implementation of each repository the app runs with.
class Dependencies {
  const Dependencies({
    required this.catalog,
    required this.settings,
    required this.session,
    required this.sync,
    required this.library,
    required this.history,
    required this.downloads,
    required this.playback,
    this.playerRequests = const Stream.empty(),
  });

  /// Made-up music, simulated playback and downloads, nothing kept on restart.
  factory Dependencies.sample() {
    final settings = InMemorySettingsRepository();
    final downloads = SimulatedDownloadRepository(
      settings,
      seed: SampleCatalog.downloads,
    );
    final history = InMemoryHistoryRepository(SampleCatalog.recentlyPlayed);
    return Dependencies(
      catalog: const SampleCatalogRepository(),
      settings: settings,
      session: InMemorySessionRepository(SampleCatalog.session),
      sync: const InMemorySyncRepository(),
      library: InMemoryLibraryRepository(SampleCatalog.library),
      history: history,
      downloads: downloads,
      playback: PlaybackRepository(
        SimulatedAudioEngine(),
        downloads,
        settings,
        history,
        initial: SampleCatalog.playback,
      ),
    );
  }

  /// The real thing: YouTube Music with sound, kept on this phone.
  static Future<Dependencies> live() async {
    final folder = (await getApplicationSupportDirectory()).path;
    final web = http.Client();
    final reader = ResumingAudioReader(const NewPipeStreamResolver(), web);

    final settingsFile = JsonStore(
      File('$folder/settings.json'),
      toJson: settingsToJson,
      fromJson: settingsFromJson,
    );
    final libraryFile = JsonStore(
      File('$folder/library.json'),
      toJson: libraryToJson,
      fromJson: libraryFromJson,
    );
    final historyFile = JsonStore(
      File('$folder/history.json'),
      toJson: tracksToJson,
      fromJson: tracksFromJson,
    );
    final downloadsFile = JsonStore(
      File('$folder/downloads.json'),
      toJson: downloadsToJson,
      fromJson: downloadsFromJson,
    );
    final playerFile = JsonStore(
      File('$folder/player.json'),
      toJson: playerToJson,
      fromJson: playerFromJson,
    );

    final settings = InMemorySettingsRepository(
      await settingsFile.load() ?? const Settings(),
    );
    final keptLibrary = await libraryFile.load();
    final library = InMemoryLibraryRepository(keptLibrary ?? const Library());
    final history = InMemoryHistoryRepository(
      await historyFile.load() ?? const [],
    );
    final network = await ConnectivityMonitor.start();
    final downloads = FileDownloadRepository(
      folder: Directory('$folder/songs'),
      reader: reader,
      web: web,
      settings: settings,
      network: network,
      initial: await downloadsFile.load() ?? const [],
    );
    settings.changes.listen(settingsFile.save);
    library.changes.listen(libraryFile.save);
    history.changes.listen(historyFile.save);
    downloads.changes
        // How far along a song is shows from its file.
        .map(
          (all) => [for (final d in all.values) d.isComplete ? d : d.waiting],
        )
        .distinct(listEquals)
        .listen(downloadsFile.save);

    final (session, sync) = await _accounts(
      folder: folder,
      web: web,
      library: library,
      hasLostLibrary: keptLibrary == null,
      keepLibrary: () => libraryFile.save(library.current),
      settings: settings,
      network: network,
    );

    // Tells Android this is music: pause for calls, duck for directions.
    final audio = await AudioSession.instance;
    await audio.configure(const AudioSessionConfiguration.music());
    final playback = PlaybackRepository(
      JustAudioEngine(reader),
      downloads,
      settings,
      history,
      initial: await playerFile.load() ?? const PlaybackState(),
    );
    playback.changes.map((now) => now.kept).distinct().listen(playerFile.save);
    await MediaSession.start(playback);
    final widget = LauncherWidget(playback, settings, downloads);
    await widget.start();

    return Dependencies(
      catalog: YouTubeCatalogRepository(InnerTubeClient(web)),
      settings: settings,
      session: session,
      sync: sync,
      library: library,
      history: history,
      downloads: downloads,
      playback: playback,
      playerRequests: widget.openings,
    );
  }

  /// Signing in and syncing, if the app was built with a Firebase project.
  static Future<(SessionRepository, SyncRepository)> _accounts({
    required String folder,
    required http.Client web,
    required LibraryRepository library,
    required bool hasLostLibrary,
    required Future<void> Function() keepLibrary,
    required SettingsRepository settings,
    required NetworkMonitor network,
  }) async {
    final project = FirebaseProject.fromEnvironment();
    if (project == null) {
      return (
        // Nothing may offer an account then.
        InMemorySessionRepository(
          const Session(displayName: 'You', canSignIn: false),
        ),
        const InMemorySyncRepository(),
      );
    }
    // In a folder of its own, which stays out of Android's backups.
    final accountFile = JsonStore(
      File('$folder/account/account.json'),
      toJson: StoredAccount.write,
      fromJson: StoredAccount.read,
    );
    final agreed = AgreedLibraries(Directory('$folder/synced'));
    if (hasLostLibrary) await agreed.forgetAll();
    final remote = FirestoreLibrary(project, web);
    final session = FirebaseSessionRepository(
      auth: FirebaseAuthClient(project, web),
      store: accountFile,
      initial: await accountFile.load(),
      eraseData: (credentials) async {
        await remote.erase(credentials);
        await agreed.forget(credentials.userId);
      },
    );
    return (
      session,
      FirebaseSyncRepository(
        session: session,
        remote: remote,
        library: library,
        keepLibrary: keepLibrary,
        agreed: agreed,
        settings: settings,
        network: network,
      ),
    );
  }

  final CatalogRepository catalog;
  final SettingsRepository settings;
  final SessionRepository session;
  final SyncRepository sync;
  final LibraryRepository library;
  final HistoryRepository history;
  final DownloadRepository downloads;
  final PlaybackRepository playback;

  /// Asks for the player from outside of the app. For one listener.
  final Stream<void> playerRequests;

  void dispose() {
    playback.dispose();
    downloads.dispose();
    history.dispose();
    sync.dispose();
    library.dispose();
    session.dispose();
    settings.dispose();
  }
}
