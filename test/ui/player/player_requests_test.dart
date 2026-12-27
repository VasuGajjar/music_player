import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/domain/models/playback_state.dart';

import '../../helpers/pump_app.dart';

void main() {
  late StreamController<void> requests;

  setUp(() => requests = StreamController());
  tearDown(() => requests.close());

  final player = find.byTooltip('Close player');
  const notSaved = "That song isn't saved on this phone.";

  testWidgets('a tap on the widget opens the player over the open tab', (
    tester,
  ) async {
    await pumpApp(tester, playerRequests: requests.stream);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    requests.add(null);
    await tester.pumpAndSettle();
    expect(player, findsOneWidget);
    expect(find.text(notSaved), findsNothing);

    await tester.tap(player);
    await tester.pumpAndSettle();
    expect(player, findsNothing);
    expect(find.byTooltip('New playlist'), findsOneWidget);
  });

  testWidgets('a tap that started the app does the same', (tester) async {
    requests.add(null);
    await pumpApp(tester, playerRequests: requests.stream);
    expect(player, findsOneWidget);

    await tester.tap(player);
    await tester.pumpAndSettle();
    expect(find.text('Rejoy'), findsOneWidget);
  });

  testWidgets('a player that is open already stays the only one', (
    tester,
  ) async {
    await pumpApp(tester, playerRequests: requests.stream);
    requests
      ..add(null)
      ..add(null);
    await tester.pumpAndSettle();
    requests.add(null);
    await tester.pumpAndSettle();

    await tester.tap(player);
    await tester.pumpAndSettle();
    expect(player, findsNothing);
  });

  testWidgets('says so when the song is not saved and the app is offline', (
    tester,
  ) async {
    await pumpApp(
      tester,
      offline: true,
      downloads: [],
      playerRequests: requests.stream,
    );
    requests.add(null);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(player, findsOneWidget);
    expect(find.text(notSaved), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('with nothing to play, the app just opens', (tester) async {
    await pumpApp(
      tester,
      playback: const PlaybackState(),
      playerRequests: requests.stream,
    );
    requests.add(null);
    await tester.pumpAndSettle();
    expect(player, findsNothing);
    expect(find.text('Rejoy'), findsOneWidget);
    expect(find.text(notSaved), findsNothing);
  });
}
