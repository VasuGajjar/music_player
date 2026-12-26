import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/config/dependencies.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/loop_mode.dart';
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

  testWidgets('shuffle switches on and off', (tester) async {
    final app = await pumpApp(
      tester,
      location: '/player',
      playback: _fromLateDrive,
    );
    bool? selected() => tester
        .widget<IconButton>(
          find.ancestor(
            of: find.byTooltip('Shuffle'),
            matching: find.byType(IconButton),
          ),
        )
        .isSelected;
    expect(selected(), isFalse);

    await tester.tap(find.byTooltip('Shuffle'));
    await tester.pumpAndSettle();
    expect(selected(), isTrue);
    expect(app.playback.current.shuffle, isTrue);
    expect(app.playback.current.track, SampleCatalog.nightBus42);

    await tester.tap(find.byTooltip('Shuffle'));
    await tester.pumpAndSettle();
    expect(selected(), isFalse);
    expect(app.playback.current.queue, _fromLateDrive.queue);
  });

  testWidgets('loop goes round its three modes, and says which is on', (
    tester,
  ) async {
    final app = await pumpApp(tester, location: '/player');

    for (final (label, next) in [
      ('Loop: queue', LoopMode.song),
      ('Loop: this song', LoopMode.off),
      ('Loop: off', LoopMode.queue),
    ]) {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
      expect(app.playback.current.loop, next);
    }
    expect(find.byTooltip('Loop: queue'), findsOneWidget);
  });

  testWidgets('all five controls fit the narrowest phones', (tester) async {
    await pumpApp(tester, location: '/player', size: const Size(320, 640));

    expect(tester.takeException(), isNull);
    final shuffle = tester.getRect(find.byTooltip('Shuffle'));
    final loop = tester.getRect(find.byTooltip('Loop: queue'));
    expect(shuffle.left, greaterThanOrEqualTo(24));
    expect(loop.right, lessThanOrEqualTo(320 - 24));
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

  group('Up next', () {
    Finder inSheet(String text) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(text),
    );

    /// The songs in the sheet, from top to bottom.
    List<String> order(WidgetTester tester) {
      final songs = [
        for (final track in SampleCatalog.tracks)
          if (inSheet(track.title).evaluate().isNotEmpty) track.title,
      ];
      double top(String title) => tester.getTopLeft(inSheet(title)).dy;
      return songs..sort((a, b) => top(a).compareTo(top(b)));
    }

    Future<void> drag(WidgetTester tester, String title, double by) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byTooltip('Move $title')),
      );
      // In steps, as a finger would.
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, by / 10));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('lists songs in the order they will play', (tester) async {
      await pumpApp(
        tester,
        location: '/player',
        playback: PlaybackState(
          track: SampleCatalog.monsoonRadio,
          queue: SampleCatalog.library.own.first.tracks,
        ),
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();

      expect(order(tester), [
        'Long Way Round',
        'Paper Lanterns',
        'Night Bus 42',
        'Second Storey',
      ]);
    });

    testWidgets('tapping anywhere on a song plays it, without a button', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        location: '/player',
        playback: _fromLateDrive,
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();
      expect(inSheet('Play'), findsNothing);

      final handle = tester.getRect(find.byTooltip('Move Long Way Round'));
      await tester.tapAt(handle.centerLeft - const Offset(10, 0));
      await tester.pumpAndSettle();
      expect(app.playback.current.track, SampleCatalog.longWayRound);
    });

    testWidgets('dragging a song down makes it play later', (tester) async {
      final app = await pumpApp(
        tester,
        location: '/player',
        playback: _fromLateDrive,
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();
      await drag(tester, 'Second Storey', 130);

      const moved = [
        'Monsoon Radio',
        'Long Way Round',
        'Second Storey',
        'Paper Lanterns',
      ];
      expect(order(tester), moved);
      expect([for (final t in app.playback.current.upNext) t.title], moved);
      expect(app.playback.current.track, SampleCatalog.nightBus42);
    });

    testWidgets('dragging a song to the top plays it next', (tester) async {
      final app = await pumpApp(
        tester,
        location: '/player',
        playback: _fromLateDrive,
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();
      await drag(tester, 'Paper Lanterns', -300);
      expect(order(tester).first, 'Paper Lanterns');

      await app.playback.next();
      await tester.pumpAndSettle();
      expect(app.playback.current.track, SampleCatalog.paperLanterns);
    });

    testWidgets('a long press on the song itself drags it too', (tester) async {
      final app = await pumpApp(
        tester,
        location: '/player',
        playback: _fromLateDrive,
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(
        tester.getCenter(inSheet('Monsoon Radio')),
      );
      await tester.pump(const Duration(seconds: 1));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(app.playback.current.upNext.first, SampleCatalog.monsoonRadio);
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('a song change in the middle of a drag moves nothing', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        location: '/player',
        playback: _fromLateDrive,
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byTooltip('Move Paper Lanterns')),
      );
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump();
      await app.playback.next();
      await tester.pump();
      await gesture.moveBy(const Offset(0, -20));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        app.playback.current.queue,
        SampleCatalog.library.own.first.tracks,
      );
    });

    testWidgets('scrolls through a queue longer than the sheet', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: '/player',
        size: smallPhone,
        textScale: 2,
        playback: PlaybackState(
          track: SampleCatalog.nightBus42,
          queue: SampleCatalog.tracks,
        ),
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        inSheet('Salt on the Window'),
        100,
        scrollable: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    group('swiping a song', () {
      Future<Dependencies> openQueue(WidgetTester tester) async {
        final app = await pumpApp(
          tester,
          location: '/player',
          playback: _fromLateDrive,
        );
        await tester.tap(find.byTooltip('Up next'));
        await tester.pumpAndSettle();
        return app;
      }

      testWidgets('to the left takes it out of the queue only', (tester) async {
        final app = await openQueue(tester);
        await swipe(tester, 'Second Storey', right: false);

        const left = ['Monsoon Radio', 'Long Way Round', 'Paper Lanterns'];
        expect(order(tester), left);
        expect([for (final t in app.playback.current.upNext) t.title], left);
        expect(app.playback.current.track, SampleCatalog.nightBus42);
        expect(app.library.current, SampleCatalog.library);
      });

      testWidgets('to the right does nothing', (tester) async {
        final app = await openQueue(tester);
        final song = inSheet('Second Storey');
        final before = tester.getTopLeft(song);
        final gesture = await tester.startGesture(tester.getCenter(song));
        await gesture.moveBy(const Offset(30, 0));
        await gesture.moveBy(const Offset(120, 0));
        await tester.pump();
        expect(tester.getTopLeft(song), before);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(app.playback.current.queue, _fromLateDrive.queue);
        expect(find.byType(BottomSheet), findsOneWidget);
      });

      testWidgets('says what it will do, and does nothing if it is short', (
        tester,
      ) async {
        final app = await openQueue(tester);
        final gesture = await tester.startGesture(
          tester.getCenter(inSheet('Second Storey')),
        );
        await gesture.moveBy(const Offset(-30, 0));
        await gesture.moveBy(const Offset(-30, 0));
        await tester.pump();
        expect(inSheet('Remove from queue'), findsOneWidget);
        // Its colour runs to the edge of the sheet.
        final revealed = find.ancestor(
          of: inSheet('Remove from queue'),
          matching: find.byType(AnimatedContainer),
        );
        expect(tester.getRect(revealed.first).right, designSize.width);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(inSheet('Remove from queue'), findsNothing);
        expect(app.playback.current.queue, _fromLateDrive.queue);
      });

      testWidgets('counts even if the music moves on before it is gone', (
        tester,
      ) async {
        final app = await openQueue(tester);
        await tester.drag(inSheet('Paper Lanterns'), const Offset(-150, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        await app.playback.next();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(app.playback.current.track, SampleCatalog.secondStorey);
        expect(order(tester), [
          'Monsoon Radio',
          'Long Way Round',
          'Night Bus 42',
        ]);
      });

      testWidgets('until none are left says how to add more', (tester) async {
        await openQueue(tester);
        for (final title in order(tester)) {
          await swipe(tester, title, right: false);
        }

        expect(
          find.text('Nothing queued. Swipe a song right to add it.'),
          findsOneWidget,
        );
      });

      testWidgets('is not needed with a screen reader', (tester) async {
        final app = await openQueue(tester);
        tester.semantics.customAction(
          find.semantics.byLabel(RegExp('Second Storey\nHalden')),
          const CustomSemanticsAction(label: 'Remove from queue'),
        );
        await tester.pumpAndSettle();

        expect(
          app.playback.current.queue,
          isNot(contains(SampleCatalog.secondStorey)),
        );
      });
    });

    testWidgets('with nothing queued, says how to add songs', (tester) async {
      await pumpApp(
        tester,
        location: '/player',
        playback: const PlaybackState(
          track: SampleCatalog.nightBus42,
          queue: [SampleCatalog.nightBus42],
        ),
      );
      await tester.tap(find.byTooltip('Up next'));
      await tester.pumpAndSettle();

      expect(
        find.text('Nothing queued. Swipe a song right to add it.'),
        findsOneWidget,
      );
    });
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
