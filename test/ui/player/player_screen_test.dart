import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/playback_state.dart';
import 'package:music_player/domain/models/track.dart';
import 'package:music_player/ui/core/theme/app_theme.dart';
import 'package:music_player/ui/core/widgets/cover_art.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/pump_app.dart';

final _fromLateDrive = PlaybackState(
  track: SampleCatalog.nightBus42,
  queue: SampleCatalog.library.own.first.tracks,
  sourcePlaylistId: 'late-drive',
);

void main() {
  testWidgets('shows the song, its artist and where it is', (tester) async {
    await pumpApp(tester, location: '/player');

    expect(find.text('Salt on the Window'), findsOneWidget);
    expect(find.text('Ines Moreau'), findsOneWidget);
    expect(find.text('1:12'), findsOneWidget);
    expect(find.text('3:46'), findsOneWidget);
    expect(find.text('Playing from YouTube Music'), findsOneWidget);
  });

  testWidgets('offline, says it plays from the phone', (tester) async {
    await pumpApp(tester, location: '/player', offline: true);

    expect(find.text('Playing from this phone'), findsOneWidget);
  });

  testWidgets('a saved song plays from the phone, online too', (tester) async {
    await pumpApp(
      tester,
      location: '/player',
      playback: const PlaybackState(track: SampleCatalog.nightBus42),
    );

    expect(find.text('Playing from this phone'), findsOneWidget);
  });

  testWidgets('like toggles', (tester) async {
    final app = await pumpApp(tester, location: '/player');
    await tester.tap(find.byTooltip('Like'));
    await tester.pumpAndSettle();

    expect(
      app.library.current.likedTrackIds,
      contains(SampleCatalog.saltOnTheWindow.id),
    );
  });

  testWidgets('next and previous move through the queue', (tester) async {
    final app = await pumpApp(
      tester,
      location: '/player',
      playback: _fromLateDrive,
    );
    await tester.tap(find.byTooltip('Next song'));
    await tester.pumpAndSettle();
    expect(find.text('Second Storey'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous song'));
    await tester.pumpAndSettle();
    expect(app.playback.current.track, SampleCatalog.nightBus42);
  });

  testWidgets('dragging the bar seeks only on release', (tester) async {
    final app = await pumpApp(tester, location: '/player');
    final slider = find.byType(Slider);
    final gesture = await tester.startGesture(tester.getCenter(slider));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(app.playback.current.position, const Duration(seconds: 72));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      app.playback.current.position,
      greaterThan(const Duration(seconds: 113)),
    );
  });

  testWidgets('the save button says where the song is', (tester) async {
    await pumpApp(tester, location: '/player');
    await tester.tap(find.text('Save to phone'));
    await tester.pump();
    expect(find.text('Saving, 10%'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text('Saved on phone'), findsOneWidget);
  });

  group('Share playlist', () {
    testWidgets('shows when signed in and playing from your own playlist', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: '/player',
        signedIn: true,
        playback: _fromLateDrive,
      );
      await tester.tap(find.text('Share playlist'));
      await tester.pumpAndSettle();

      expect(find.text('Share Late drive'), findsOneWidget);
    });

    testWidgets('is hidden for guests', (tester) async {
      await pumpApp(tester, location: '/player', playback: _fromLateDrive);

      expect(find.text('Share playlist'), findsNothing);
    });

    testWidgets('is hidden when not playing from a playlist', (tester) async {
      await pumpApp(tester, location: '/player', signedIn: true);

      expect(find.text('Share playlist'), findsNothing);
    });
  });

  testWidgets("a sheet over the player keeps the app's own colours", (
    tester,
  ) async {
    // Dark ink on a light cover, which would vanish on a dark sheet.
    await pumpApp(
      tester,
      location: '/player',
      playback: PlaybackState(
        track: SampleCatalog.paperLanterns,
        queue: SampleCatalog.tracks,
      ),
    );
    await tester.tap(find.byTooltip('Up next'));
    await tester.pumpAndSettle();

    Color? colorOf(String text) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(text),
          ),
        )
        .text
        .style
        ?.color;
    expect(colorOf('Up next'), AppTheme.dark.colorScheme.onSurface);
    expect(colorOf('Night Bus 42'), AppTheme.dark.colorScheme.onSurface);
    expect(colorOf('Done'), AppTheme.dark.colorScheme.primary);
  });

  testWidgets('Up next plays the song you pick and closes', (tester) async {
    final app = await pumpApp(
      tester,
      location: '/player',
      playback: _fromLateDrive,
    );
    await tester.tap(find.byTooltip('Up next'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Night Bus 42'),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Long Way Round'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(app.playback.current.track, SampleCatalog.longWayRound);
    expect(app.playback.current.sourcePlaylistId, 'late-drive');
  });

  testWidgets('closing returns to where you were', (tester) async {
    await pumpApp(tester, location: '/search');
    await tester.tap(find.bySemanticsLabel(RegExp('Open player')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close player'));
    await tester.pumpAndSettle();

    expect(find.text('Popular right now'), findsOneWidget);
  });

  testWidgets('artwork shrinks so every control stays on a small screen', (
    tester,
  ) async {
    await pumpApp(tester, location: '/player', size: smallPhone);

    expect(tester.getSize(find.byType(CoverArt)).height, lessThan(360));
    expect(
      tester.getBottomLeft(find.text('Save to phone')).dy,
      lessThanOrEqualTo(640),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolls instead of breaking in a split-screen window', (
    tester,
  ) async {
    await pumpApp(tester, location: '/player', size: const Size(360, 320));

    expect(tester.takeException(), isNull);
  });

  group('on a slow or broken connection', () {
    testWidgets('shows that a song is on its way', (tester) async {
      final engine = FakeAudioEngine();
      final app = await pumpApp(tester, location: '/player', engine: engine);
      final gate = engine.gates[SampleCatalog.lowSun.id] = Completer();
      unawaited(app.playback.play(SampleCatalog.lowSun));
      // Not pumpAndSettle: the ring never stops turning.
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsWidgets);
      // It can still be called off.
      expect(find.byTooltip('Pause'), findsWidgets);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('says which song was skipped', (tester) async {
      final engine = FakeAudioEngine()..broken.add(SampleCatalog.lowSun.id);
      final app = await pumpApp(tester, location: '/player', engine: engine);
      await app.playback.play(SampleCatalog.lowSun);
      await tester.pump();

      expect(
        find.text("Couldn't play Low Sun, so it was skipped."),
        findsOneWidget,
      );
      await dismissToast(tester);
    });

    testWidgets('waits for the length of a song that came without one', (
      tester,
    ) async {
      const unknown = Track(
        id: 'unknown',
        title: 'Unknown',
        artist: 'Someone',
        cover: CoverStyle.bus,
      );
      final engine = FakeAudioEngine();
      final app = await pumpApp(
        tester,
        location: '/player',
        engine: engine,
        playback: const PlaybackState(track: unknown, queue: [unknown]),
      );
      expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);

      engine.length = const Duration(seconds: 185);
      await app.playback.toggle();
      await tester.pumpAndSettle();
      expect(find.text('3:05'), findsOneWidget);
      expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNotNull);
    });
  });
}
