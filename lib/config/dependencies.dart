import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/repositories/catalog_repository.dart';
import '../data/repositories/download_repository.dart';
import '../data/repositories/file_download_repository.dart';
import '../data/repositories/history_repository.dart';
import '../data/repositories/in_memory_history_repository.dart';
import '../data/repositories/in_memory_library_repository.dart';
import '../data/repositories/in_memory_session_repository.dart';
import '../data/repositories/in_memory_settings_repository.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/playback_repository.dart';
import '../data/repositories/sample_catalog_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/simulated_download_repository.dart';
import '../data/repositories/youtube_catalog_repository.dart';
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
import '../domain/models/session.dart';
import '../domain/models/settings.dart';
import '../media_session/media_session.dart';

/// Everything the UI is built on. This is the only file that decides which
/// implementation of each repository the app runs with.
class Dependencies {
  const Dependencies({
    required this.catalog,
    required this.settings,
    required this.session,
    required this.library,
    required this.history,
    required this.downloads,
    required this.playback,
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

    final settings = InMemorySettingsRepository(
      await settingsFile.load() ?? const Settings(),
    );
    final library = InMemoryLibraryRepository(
      await libraryFile.load() ?? const Library(),
    );
    final history = InMemoryHistoryRepository(
      await historyFile.load() ?? const [],
    );
    final downloads = FileDownloadRepository(
      folder: Directory('$folder/songs'),
      reader: reader,
      web: web,
      settings: settings,
      network: await ConnectivityMonitor.start(),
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

    // Tells Android this is music: pause for calls, duck for directions.
    final audio = await AudioSession.instance;
    await audio.configure(const AudioSessionConfiguration.music());
    final playback = PlaybackRepository(
      JustAudioEngine(reader),
      downloads,
      settings,
      history,
    );
    await MediaSession.start(playback);

    return Dependencies(
      catalog: YouTubeCatalogRepository(InnerTubeClient(web)),
      settings: settings,
      // There are no accounts yet, so nothing may offer one.
      session: InMemorySessionRepository(
        const Session(displayName: 'You', canSignIn: false),
      ),
      library: library,
      history: history,
      downloads: downloads,
      playback: playback,
    );
  }

  final CatalogRepository catalog;
  final SettingsRepository settings;
  final SessionRepository session;
  final LibraryRepository library;
  final HistoryRepository history;
  final DownloadRepository downloads;
  final PlaybackRepository playback;

  void dispose() {
    playback.dispose();
    downloads.dispose();
    history.dispose();
    library.dispose();
    session.dispose();
    settings.dispose();
  }
}
