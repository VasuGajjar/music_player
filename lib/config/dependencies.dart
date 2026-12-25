import '../data/repositories/catalog_repository.dart';
import '../data/repositories/download_repository.dart';
import '../data/repositories/in_memory_library_repository.dart';
import '../data/repositories/in_memory_session_repository.dart';
import '../data/repositories/in_memory_settings_repository.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/playback_repository.dart';
import '../data/repositories/sample_catalog_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/simulated_download_repository.dart';
import '../data/services/sample_catalog.dart';
import '../data/services/simulated_audio_engine.dart';

/// Everything the UI is built on. This is the only file that decides which
/// implementation of each repository the app runs with.
class Dependencies {
  const Dependencies({
    required this.catalog,
    required this.settings,
    required this.session,
    required this.library,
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
    return Dependencies(
      catalog: const SampleCatalogRepository(),
      settings: settings,
      session: InMemorySessionRepository(SampleCatalog.session),
      library: InMemoryLibraryRepository(SampleCatalog.library),
      downloads: downloads,
      playback: PlaybackRepository(
        SimulatedAudioEngine(),
        downloads,
        settings,
        initial: SampleCatalog.playback,
      ),
    );
  }

  final CatalogRepository catalog;
  final SettingsRepository settings;
  final SessionRepository session;
  final LibraryRepository library;
  final DownloadRepository downloads;
  final PlaybackRepository playback;

  void dispose() {
    playback.dispose();
    downloads.dispose();
    library.dispose();
    session.dispose();
    settings.dispose();
  }
}
