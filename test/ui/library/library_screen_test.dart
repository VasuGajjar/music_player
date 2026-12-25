import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/download.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('lists playlists with their subtitles', (tester) async {
    await pumpApp(tester, location: '/library');

    expect(find.text('5 songs, with Riya and Dev'), findsOneWidget);
    expect(find.text('Focus, no words'), findsOneWidget);
  });

  testWidgets('"Saved on phone" lists songs, count and size', (tester) async {
    await pumpApp(tester, location: '/library');
    await tester.tap(find.text('Saved on phone'));
    await tester.pumpAndSettle();

    expect(find.text('4 songs ready offline'), findsOneWidget);
    expect(find.text('28 MB on this phone'), findsOneWidget);
    expect(find.text('Night Bus 42'), findsOneWidget);
    expect(find.text('Late drive'), findsNothing);
  });

  testWidgets('removing a song updates the list and says so', (tester) async {
    await pumpApp(tester, location: '/library?show=saved');
    await tester.tap(find.byTooltip('Remove Night Bus 42 from phone'));
    await tester.pumpAndSettle();

    expect(find.text('Removed from this phone'), findsOneWidget);
    expect(find.text('3 songs ready offline'), findsOneWidget);
    expect(find.text('Night Bus 42'), findsNothing);
    await dismissToast(tester);
  });

  testWidgets('a song that could not be saved can be tried again', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      location: '/library?show=saved',
      downloads: const [
        Download(track: SampleCatalog.lowSun, percent: 40, hasFailed: true),
      ],
    );
    expect(find.text("Couldn't save. Tap to retry."), findsOneWidget);

    await tester.tap(find.byTooltip('Save Low Sun to phone'));
    await tester.pump();
    expect(app.downloads.current['low-sun']!.hasFailed, isFalse);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove Low Sun from phone'), findsOneWidget);
  });

  testWidgets('with nothing saved, explains how to save', (tester) async {
    await pumpApp(tester, location: '/library?show=saved', downloads: []);

    expect(find.text('0 songs ready offline'), findsOneWidget);
    expect(
      find.text(
        'Nothing saved yet. Tap the arrow beside a song to keep it here.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Play saved songs'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to play yet'), findsOneWidget);
    await dismissToast(tester);
  });

  group('New playlist', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byTooltip('New playlist'));
      await tester.pumpAndSettle();
    }

    testWidgets('opens the new playlist, ready to add songs', (tester) async {
      final app = await pumpApp(tester, location: '/library');
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Road trip');
      await tester.tap(find.text('Create playlist'));
      await tester.pumpAndSettle();
      expect(find.text('Add songs'), findsOneWidget);

      await tester.tap(find.text('Paper Lanterns'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Paper Lanterns'),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('Road trip'), findsOneWidget);
      expect(find.text('1 song'), findsOneWidget);
      expect(find.text('Paper Lanterns'), findsOneWidget);
      expect(app.library.current.own.first.name, 'Road trip');
    });

    testWidgets('offers friend settings only when signed in', (tester) async {
      await pumpApp(tester, location: '/library');
      await open(tester);
      expect(find.text('Friends can add songs'), findsNothing);
    });

    testWidgets('friends can be kept from adding songs', (tester) async {
      final app = await pumpApp(tester, location: '/library', signedIn: true);
      await open(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create playlist'));
      await tester.pumpAndSettle();

      expect(app.library.current.own.first.friendsCanAdd, isFalse);
    });

    testWidgets('Cancel creates nothing', (tester) async {
      final app = await pumpApp(tester, location: '/library');
      await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(app.library.current.own, hasLength(3));
    });

    testWidgets('stays above the keyboard on a small phone at 200%', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: '/library',
        size: smallPhone,
        textScale: 2,
        signedIn: true,
      );
      await open(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(360));
    });
  });
}
