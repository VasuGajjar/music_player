import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playlist.dart';
import 'package:music_player/domain/models/track.dart';

import '../../helpers/pump_app.dart';

const _lateDrive = '/library/playlist/late-drive';
const _youTube = '/library/playlist/yt-monsoon-evenings';

/// A YouTube Music playlist, as the catalogue hands it over.
class _MixedCatalog extends SampleCatalogRepository {
  const _MixedCatalog();

  @override
  Future<Playlist?> playlist(String id) async => const Playlist(
    id: 'mixed',
    name: 'Mixed',
    cover: CoverStyle.bus,
    source: PlaylistSource.youtubeMusic,
    entries: [
      PlaylistEntry(track: SampleCatalog.lowSun),
      PlaylistEntry(
        track: Track(
          id: 'live',
          title: 'Live at Dawn',
          artist: 'Mira Vale',
          cover: CoverStyle.salt,
          isVideo: true,
        ),
      ),
    ],
  );
}

class _FlakyCatalog extends SampleCatalogRepository {
  bool online = false;

  @override
  Future<Playlist?> playlist(String id) async =>
      online ? super.playlist(id) : throw Exception('no signal');
}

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

    await tester.tap(find.byTooltip('Back'));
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

  testWidgets('lists videos below the songs, and plays in that order', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      location: '/library/playlist/mixed',
      catalog: const _MixedCatalog(),
    );
    final song = tester.getTopLeft(find.text('Low Sun')).dy;
    final heading = tester.getTopLeft(find.text('Videos')).dy;
    final video = tester.getTopLeft(find.text('Live at Dawn')).dy;
    expect(song, lessThan(heading));
    expect(heading, lessThan(video));

    await tester.tap(find.text('Low Sun'));
    await tester.pumpAndSettle();
    expect(app.playback.current.queue.map((t) => t.id), ['low-sun', 'live']);
  });

  testWidgets('a playlist without videos has no such heading', (tester) async {
    await pumpApp(tester, location: _youTube);
    expect(find.text('Videos'), findsNothing);
  });

  testWidgets('a playlist that fails to load stays, and can be retried', (
    tester,
  ) async {
    final catalog = _FlakyCatalog();
    await pumpApp(tester, location: _youTube, catalog: catalog);
    expect(find.text("Couldn't load music."), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);

    catalog.online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Monsoon evenings'), findsOneWidget);
  });

  testWidgets('a playlist that does not exist leads to the library', (
    tester,
  ) async {
    await pumpApp(tester, location: '/library/playlist/nothing');
    expect(find.text('Kitchen Sunday'), findsOneWidget);
  });

  group('Edit', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Edit playlist'));
      await tester.pumpAndSettle();
    }

    testWidgets('is only for your own playlists', (tester) async {
      await pumpApp(tester, location: _youTube);
      expect(find.byTooltip('Edit playlist'), findsNothing);
    });

    testWidgets('renames, however the sheet is closed', (tester) async {
      final app = await pumpApp(tester, location: _lateDrive);
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Night drive');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Night drive'), findsOneWidget);

      await open(tester);
      await tester.enterText(find.byType(TextField), 'Dawn drive');
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(app.library.current.own.first.name, 'Dawn drive');
    });

    testWidgets('a cleared name is left as it was', (tester) async {
      final app = await pumpApp(tester, location: _lateDrive);
      await open(tester);
      await tester.enterText(find.byType(TextField), ' ');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(app.library.current.own.first.name, 'Late drive');
    });

    testWidgets('takes songs off', (tester) async {
      final app = await pumpApp(tester, location: _lateDrive);
      final [first, ...rest] = app.library.current.own.first.tracks;
      await open(tester);
      await tester.tap(find.text('Remove').first);
      await tester.pumpAndSettle();

      expect(app.library.current.own.first.tracks, rest);
      expect(rest, isNot(contains(first)));
    });

    testWidgets('asks before deleting, then goes back', (tester) async {
      final app = await pumpApp(tester, location: _lateDrive);
      await open(tester);
      await scrollTo(tester, find.text('Delete playlist'));
      await tester.tap(find.text('Delete playlist'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Late drive?'), findsOneWidget);
      expect(app.library.current.own, hasLength(3));

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(app.library.current.own, hasLength(2));
      expect(find.text('Kitchen Sunday'), findsOneWidget);
      expect(find.text('Late drive'), findsNothing);
      expect(find.text('Deleted Late drive'), findsOneWidget);
      await dismissToast(tester);
    });

    testWidgets('backing out of deleting keeps the playlist', (tester) async {
      final app = await pumpApp(tester, location: _lateDrive);
      await open(tester);
      await scrollTo(tester, find.text('Delete playlist'));
      await tester.tap(find.text('Delete playlist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(app.library.current.own, hasLength(3));
    });

    testWidgets('fits a small phone with text at 200%', (tester) async {
      await pumpApp(
        tester,
        location: _lateDrive,
        size: smallPhone,
        textScale: 2,
      );
      await open(tester);

      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a playlist deleted elsewhere says so, and stays put', (
    tester,
  ) async {
    final app = await pumpApp(tester, location: _lateDrive);
    await app.library.deletePlaylist('late-drive');
    await tester.pumpAndSettle();

    expect(find.text('This playlist was deleted.'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Kitchen Sunday'), findsOneWidget);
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
      expect(find.text('rejoy.example/p/late-drive'), findsOneWidget);

      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
      expect(copied, 'https://rejoy.example/p/late-drive');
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
