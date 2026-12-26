import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/domain/models/playback_state.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('tabs switch screens', (tester) async {
    await pumpApp(tester);
    expect(find.text('Viber'), findsOneWidget);

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Popular right now'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Kitchen Sunday'), findsOneWidget);
  });

  testWidgets('a tab keeps its scroll position', (tester) async {
    await pumpApp(tester, size: smallPhone);
    await tester.drag(find.text('New on YouTube Music'), const Offset(0, -300));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('Playlists by YouTube Music'));

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Playlists by YouTube Music')), before);
  });

  testWidgets('system back from another tab returns to Home first', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Viber'), findsOneWidget);
  });

  testWidgets('system back from a playlist returns to the library', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kitchen Sunday'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Play playlist'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byTooltip('New playlist'), findsOneWidget);
  });

  testWidgets('the mini player plays and pauses', (tester) async {
    final app = await pumpApp(tester);

    await tester.tap(find.byTooltip('Play'));
    await tester.pumpAndSettle();
    expect(app.playback.current.playing, isTrue);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(app.playback.current.playing, isFalse);
  });

  testWidgets('the mini player opens the full player', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.bySemanticsLabel(RegExp('Open player')));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Close player'), findsOneWidget);
  });

  testWidgets('the tabs sit right under the mini player on a phone with a '
      'status bar', (tester) async {
    await pumpApp(tester, insets: const EdgeInsets.only(top: 52, bottom: 24));

    final player = tester.getRect(find.bySemanticsLabel(RegExp('Open player')));
    final label = tester.getRect(find.text('Home'));
    expect(label.top - player.bottom, lessThan(60));
    expect(label.bottom, lessThan(designSize.height - 24));
  });

  testWidgets('no mini player before anything has been played', (tester) async {
    await pumpApp(tester, playback: const PlaybackState());

    expect(find.byTooltip('Play'), findsNothing);
  });

  testWidgets('tapping a song that is not saved while offline explains why', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      location: '/library/playlist/kitchen-sunday',
      offline: true,
    );
    await tester.tap(find.text('Slow Ferry'));
    await tester.pumpAndSettle();

    expect(find.text("That song isn't saved on this phone."), findsOneWidget);
    expect(app.playback.current.playing, isFalse);

    await dismissToast(tester);
    expect(find.text("That song isn't saved on this phone."), findsNothing);
  });

  for (final path in ['/library/playlist/nope', '/join/nope']) {
    testWidgets('$path, which does not exist, lands on the library', (
      tester,
    ) async {
      await pumpApp(tester, location: path);

      expect(find.byTooltip('New playlist'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('/player with nothing playing lands on Home', (tester) async {
    await pumpApp(tester, location: '/player', playback: const PlaybackState());

    expect(find.text('Viber'), findsOneWidget);
  });

  testWidgets('an unknown address lands on Home', (tester) async {
    await pumpApp(tester, location: '/what/is/this');

    expect(find.text('Viber'), findsOneWidget);
  });

  group('fits a small phone with text at 200%', () {
    for (final path in [
      '/home',
      '/search',
      '/library',
      '/library?show=saved',
      '/library/playlist/late-drive',
      '/library/playlist/yt-late-night-indie',
      '/search/artist/kite-theory',
      '/player',
      '/join/late-drive',
    ]) {
      testWidgets(path, (tester) async {
        await pumpApp(
          tester,
          location: path,
          size: smallPhone,
          textScale: 2,
          signedIn: true,
        );

        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('content stays readable on a wide screen', (tester) async {
    await pumpApp(
      tester,
      location: '/library/playlist/late-drive',
      size: const Size(1280, 800),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Late drive')).dx, greaterThan(300));
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
