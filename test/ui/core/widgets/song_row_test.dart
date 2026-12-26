import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playback_state.dart';

import '../../../helpers/pump_app.dart';

const _focus = '/library/playlist/focus-no-words';

void main() {
  group('swiping right', () {
    testWidgets('adds the song to the queue', (tester) async {
      final app = await pumpApp(
        tester,
        location: _focus,
        playback: const PlaybackState(
          track: SampleCatalog.nightBus42,
          queue: [SampleCatalog.nightBus42],
        ),
      );
      await swipe(tester, 'Low Sun', right: true);

      expect(find.text('Added to queue'), findsOneWidget);
      expect(app.playback.current.upNext, [SampleCatalog.lowSun]);
      expect(app.playback.current.track, SampleCatalog.nightBus42);
      expect(app.downloads.current, isNot(contains('low-sun')));
      await dismissToast(tester);
    });

    testWidgets('says so when the song is already in it', (tester) async {
      final app = await pumpApp(tester, location: _focus);
      final before = app.playback.current.queue;
      await swipe(tester, 'Low Sun', right: true);

      expect(find.text('Already in the queue'), findsOneWidget);
      expect(app.playback.current.queue, before);
      await dismissToast(tester);
    });

    testWidgets('with nothing playing, puts the song in the player', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        location: _focus,
        playback: const PlaybackState(),
      );
      await swipe(tester, 'Low Sun', right: true);

      expect(find.bySemanticsLabel(RegExp('Open player')), findsOneWidget);
      expect(app.playback.current.playing, isFalse);
      await dismissToast(tester);
    });
  });

  group('swiping left', () {
    testWidgets('saves the song, showing progress only meanwhile', (
      tester,
    ) async {
      final app = await pumpApp(tester, location: _focus);
      expect(find.byTooltip('Stop saving Low Sun'), findsNothing);

      await tester.drag(find.text('Low Sun').last, const Offset(-150, 0));
      await tester.pump();
      expect(find.text('Saving, 10%'), findsOneWidget);
      expect(find.byTooltip('Stop saving Low Sun'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(app.downloads.current['low-sun']!.isComplete, isTrue);
      expect(find.byTooltip('Stop saving Low Sun'), findsNothing);
    });

    testWidgets('can be called off from the progress ring', (tester) async {
      final app = await pumpApp(tester, location: _focus);
      await swipe(tester, 'Low Sun', right: false);
      await tester.tap(find.byTooltip('Stop saving Low Sun'));
      await tester.pumpAndSettle();

      expect(app.downloads.current, isNot(contains('low-sun')));
      await dismissToast(tester);
    });

    testWidgets('never removes a song that is saved', (tester) async {
      final app = await pumpApp(tester, location: _focus);
      await swipe(tester, 'Paper Lanterns', right: false);

      expect(find.text('Already saved on this phone'), findsOneWidget);
      expect(app.downloads.current['paper-lanterns']!.isComplete, isTrue);
      await dismissToast(tester);
    });

    testWidgets('offline, explains why it cannot save', (tester) async {
      await pumpApp(tester, location: _focus, offline: true);
      await swipe(tester, 'Low Sun', right: false);

      expect(find.text('Go online to save songs.'), findsOneWidget);
      await dismissToast(tester);
    });
  });

  testWidgets('says what a swipe will do, and does nothing if it is short', (
    tester,
  ) async {
    final app = await pumpApp(tester, location: _focus);
    final before = app.playback.current;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Low Sun').last),
    );
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(find.text('Add to queue'), findsOneWidget);

    await gesture.moveBy(const Offset(-80, 0));
    await tester.pump();
    expect(find.text('Save to phone'), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Save to phone'), findsNothing);
    expect(app.playback.current, before);
    expect(app.downloads.current, isNot(contains('low-sun')));
  });

  testWidgets('screen readers can do both without swiping', (tester) async {
    final app = await pumpApp(tester, location: _focus);
    final song = find.semantics.byLabel(RegExp('^Low Sun\nMira Vale'));
    tester.semantics.customAction(
      song,
      const CustomSemanticsAction(label: 'Save to phone'),
    );
    await tester.pump();
    expect(app.downloads.current, contains('low-sun'));

    tester.semantics.customAction(
      song,
      const CustomSemanticsAction(label: 'Add to queue'),
    );
    await tester.pump();
    expect(find.text('Already in the queue'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  group('the plus button', () {
    Future<void> open(WidgetTester tester, String title) async {
      await tester.tap(find.byTooltip('Add $title to a playlist'));
      await tester.pumpAndSettle();
    }

    Finder inSheet(String text) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(text),
    );

    testWidgets('adds the song to the playlist you pick', (tester) async {
      final app = await pumpApp(tester, location: _focus);
      await open(tester, 'Low Sun');
      expect(inSheet('Add to playlist'), findsOneWidget);
      await tester.tap(inSheet('Late drive'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Added to Late drive'), findsOneWidget);
      expect(app.library.current.own.first.tracks.last, SampleCatalog.lowSun);
      await dismissToast(tester);
    });

    testWidgets('marks playlists that already have the song', (tester) async {
      final app = await pumpApp(tester, location: _focus);
      await open(tester, 'Low Sun');
      expect(inSheet('Added'), findsOneWidget);
      await tester.tap(inSheet('Focus, no words'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(app.library.current, SampleCatalog.library);
    });

    testWidgets('can start a new playlist with the song', (tester) async {
      final app = await pumpApp(
        tester,
        location: '/search',
        library: const Library(),
      );
      await open(tester, 'Low Sun');
      await tester.tap(inSheet('New playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Road trip');
      await tester.tap(find.text('Create playlist'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Added to Road trip'), findsOneWidget);
      expect(app.library.current.own.single.tracks, [SampleCatalog.lowSun]);
      await dismissToast(tester);
    });

    testWidgets('leaves playlists alone when a new one is called off', (
      tester,
    ) async {
      final app = await pumpApp(tester, location: _focus);
      await open(tester, 'Low Sun');
      await tester.tap(inSheet('New playlist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(inSheet('Late drive'), findsOneWidget);
      expect(app.library.current, SampleCatalog.library);
    });
  });
}
