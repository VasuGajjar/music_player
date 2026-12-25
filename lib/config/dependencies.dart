import 'package:audio_session/audio_session.dart';
import 'package:http/http.dart' as http;

import '../data/repositories/catalog_repository.dart';
import '../data/repositories/download_repository.dart';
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
import '../data/services/just_audio_engine.dart';
import '../data/services/newpipe_stream_resolver.dart';
import '../data/services/resuming_audio_reader.dart';
import '../data/services/sample_catalog.dart';
import '../data/services/simulated_audio_engine.dart';
import '../data/services/youtube_music/innertube_client.dart';
import '../domain/models/session.dart';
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

  /// The real thing: YouTube Music, with sound.
  static Future<Dependencies> live() async {
    final web = http.Client();
    final settings = InMemorySettingsRepository();
    final downloads = SimulatedDownloadRepository(settings);
    final history = InMemoryHistoryRepository();

    // Tells Android this is music: pause for calls, duck for directions.
    final audio = await AudioSession.instance;
    await audio.configure(const AudioSessionConfiguration.music());
    final playback = PlaybackRepository(
      JustAudioEngine(ResumingAudioReader(const NewPipeStreamResolver(), web)),
      downloads,
      settings,
      history,
    );
    await MediaSession.start(playback);

    return Dependencies(
      catalog: YouTubeCatalogRepository(InnerTubeClient(web)),
      settings: settings,
      session: InMemorySessionRepository(const Session(displayName: 'You')),
      library: InMemoryLibraryRepository(),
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
