import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/library.dart';

import '../../helpers/pump_app.dart';

const _lateDrive = '/library/playlist/late-drive';
const _youTube = '/library/playlist/yt-monsoon-evenings';

void main() {
  testWidgets('shows who added each song', (tester) async {
    await pumpApp(tester, location: _lateDrive);

    expect(find.text('Paper Motel, added by Riya'), findsOneWidget);
    expect(find.text('Arun and the Tides, added by you'), findsOneWidget);
  });

  testWidgets('guests can edit but not share', (tester) async {
    await pumpApp(tester, location: _lateDrive);

    expect(find.byTooltip('Add songs'), findsOneWidget);
    expect(find.text('Share'), findsNothing);
  });

  testWidgets('a YouTube playlist can be added to the library, not edited', (
    tester,
  ) async {
    await pumpApp(tester, location: _youTube, signedIn: true);
    expect(find.byTooltip('Add songs'), findsNothing);
    expect(find.text('Share'), findsNothing);

    await tester.tap(find.text('Add to library'));
    await tester.pumpAndSettle();
    expect(find.text('In library'), findsOneWidget);
    expect(find.text('Added to your library'), findsOneWidget);
    await dismissToast(tester);

    await tester.tap(find.byTooltip('Back to library'));
    await tester.pumpAndSettle();
    expect(find.text('4 songs, by YouTube Music'), findsOneWidget);
  });

  testWidgets('Save all goes through saving to saved', (tester) async {
    await pumpApp(tester, location: _lateDrive);
    await tester.tap(find.text('Save all'));
    await tester.pump();
    expect(find.text('Saving…'), findsOneWidget);
    expect(find.text('Saving, 10%'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('offline, Save all explains why it cannot', (tester) async {
    await pumpApp(tester, location: _lateDrive, offline: true);
    await tester.tap(find.text('Save all'));
    await tester.pumpAndSettle();

    expect(find.text('Go online to save songs.'), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('playing queues the playlist and remembers it', (tester) async {
    final app = await pumpApp(tester, location: _lateDrive);
    await tester.tap(find.byTooltip('Play playlist'));
    await tester.pumpAndSettle();

    final playback = app.playback.current;
    expect(playback.track, SampleCatalog.nightBus42);
    expect(playback.queue, hasLength(5));
    expect(playback.sourcePlaylistId, 'late-drive');
  });

  testWidgets('offline, playing skips to the first saved song', (tester) async {
    final app = await pumpApp(tester, location: _youTube, offline: true);
    await tester.tap(find.byTooltip('Play playlist'));
    await tester.pumpAndSettle();

    expect(app.playback.current.track, SampleCatalog.paperLanterns);
  });

  testWidgets('an empty playlist says how to fill it', (tester) async {
    final empty = SampleCatalog.library.own.first.copyWith(entries: []);
    await pumpApp(
      tester,
      location: _lateDrive,
      library: Library(own: [empty]),
    );
    expect(
      find.text('No songs yet. Tap the plus to add some.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Play playlist'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to play yet'), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('a 200-character name wraps without breaking the screen', (
    tester,
  ) async {
    final long = SampleCatalog.library.own.first.copyWith(name: 'Aa' * 100);
    await pumpApp(
      tester,
      location: _lateDrive,
      library: Library(own: [long]),
      size: smallPhone,
    );

    expect(tester.takeException(), isNull);
  });

  group('Share', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
    }

    testWidgets('copies exactly the link it shows', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await pumpApp(tester, location: _lateDrive, signedIn: true);
      await open(tester);
      expect(find.text('viber.example/p/late-drive'), findsOneWidget);

      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
      expect(copied, 'https://viber.example/p/late-drive');
      expect(find.text('Copied'), findsOneWidget);
    });

    testWidgets('lists members and how they joined', (tester) async {
      await pumpApp(tester, location: _lateDrive, signedIn: true);
      await open(tester);

      expect(find.text('Share Late drive'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);
      expect(find.text('Signed in'), findsOneWidget);
      expect(find.text('Guest'), findsOneWidget);
    });

    testWidgets('options are kept on this playlist', (tester) async {
      final app = await pumpApp(tester, location: _lateDrive, signedIn: true);
      await open(tester);
      await tester.tap(find.byType(Switch).first);
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();

      final [lateDrive, kitchen, _] = app.library.current.own;
      expect(
        (lateDrive.friendsCanAdd, lateDrive.requiresSignIn),
        (false, true),
      );
      expect((kitchen.friendsCanAdd, kitchen.requiresSignIn), (true, false));
    });

    testWidgets('"See what friends see" previews the invitation', (
      tester,
    ) async {
      await pumpApp(tester, location: _lateDrive, signedIn: true);
      await open(tester);
      await scrollTo(tester, find.text('See what friends see'));
      await tester.tap(find.text('See what friends see'));
      await tester.pumpAndSettle();
      expect(find.text('Join as guest'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Play playlist'), findsOneWidget);
    });

    testWidgets('fits a small phone with text at 200%', (tester) async {
      await pumpApp(
        tester,
        location: _lateDrive,
        signedIn: true,
        size: smallPhone,
        textScale: 2,
      );
      await open(tester);

      expect(tester.takeException(), isNull);
    });
  });
}
