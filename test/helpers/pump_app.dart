import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app.dart';
import 'package:music_player/config/dependencies.dart';
import 'package:music_player/data/repositories/catalog_repository.dart';
import 'package:music_player/data/repositories/in_memory_history_repository.dart';
import 'package:music_player/data/repositories/in_memory_library_repository.dart';
import 'package:music_player/data/repositories/in_memory_session_repository.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/repositories/in_memory_sync_repository.dart';
import 'package:music_player/data/repositories/playback_repository.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/repositories/session_repository.dart';
import 'package:music_player/data/repositories/simulated_download_repository.dart';
import 'package:music_player/data/repositories/sync_repository.dart';
import 'package:music_player/data/services/audio_engine.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/data/services/simulated_audio_engine.dart';
import 'package:music_player/domain/models/download.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playback_state.dart';
import 'package:music_player/domain/models/settings.dart';
import 'package:music_player/domain/models/track.dart';
import 'package:music_player/routing/routes.dart';

const designSize = Size(390, 844);
const smallPhone = Size(360, 640);

/// The four finished sample downloads, so nothing changes while a test runs.
final finishedDownloads = [
  for (final d in SampleCatalog.downloads)
    if (d.isComplete) d,
];

/// Starts the whole app on sample data at [location] and returns the
/// repositories behind it.
Future<Dependencies> pumpApp(
  WidgetTester tester, {
  String location = Routes.home,
  Size size = designSize,
  double textScale = 1,
  EdgeInsets insets = EdgeInsets.zero,
  bool offline = false,
  bool signedIn = false,
  bool canSignIn = true,
  SessionRepository? session,
  SyncRepository sync = const InMemorySyncRepository(),
  List<Download>? downloads,
  Library? library,
  CatalogRepository catalog = const SampleCatalogRepository(),
  PlaybackState playback = SampleCatalog.playback,
  AudioEngine? engine,
  List<Track>? recentlyPlayed,
  Stream<void> playerRequests = const Stream.empty(),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = FakeViewPadding(top: insets.top, bottom: insets.bottom)
    ..viewPadding = FakeViewPadding(top: insets.top, bottom: insets.bottom);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final settings = InMemorySettingsRepository(Settings(offline: offline));
  final downloadRepository = SimulatedDownloadRepository(
    settings,
    seed: downloads ?? finishedDownloads,
  );
  final history = InMemoryHistoryRepository(
    recentlyPlayed ?? SampleCatalog.recentlyPlayed,
  );
  final dependencies = Dependencies(
    catalog: catalog,
    settings: settings,
    session:
        session ??
        InMemorySessionRepository(
          SampleCatalog.session.copyWith(
            signedIn: signedIn,
            canSignIn: canSignIn,
          ),
        ),
    sync: sync,
    library: InMemoryLibraryRepository(library ?? SampleCatalog.library),
    history: history,
    downloads: downloadRepository,
    playback: PlaybackRepository(
      engine ?? SimulatedAudioEngine(),
      downloadRepository,
      settings,
      history,
      initial: playback,
    ),
    playerRequests: playerRequests,
  );
  await tester.pumpWidget(
    RejoyApp(dependencies: dependencies, initialLocation: location),
  );
  await tester.pumpAndSettle();
  return dependencies;
}

/// Lets a toast run its course, so it can't hide or outlive anything.
Future<void> dismissToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

/// Scrolls the screen (not a shelf or a sheet) until [finder] is on it.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last,
  );
  await tester.pumpAndSettle();
}

/// Swipes the row of the song called [title] far enough to do something.
Future<void> swipe(
  WidgetTester tester,
  String title, {
  required bool right,
}) async {
  await tester.drag(find.text(title).last, Offset(right ? 150 : -150, 0));
  await tester.pumpAndSettle();
}
