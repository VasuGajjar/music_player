import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/artist.dart';
import 'package:music_player/domain/models/artist_profile.dart';
import 'package:music_player/domain/models/playlist.dart';

import '../../helpers/pump_app.dart';

const _kiteTheory = '/search/artist/kite-theory';

class _FlakyCatalog extends SampleCatalogRepository {
  bool online = false;

  @override
  Future<ArtistProfile?> artist(String id) async =>
      online ? super.artist(id) : throw Exception('no signal');
}

/// Finds artists, but not the full list of their top songs.
class _NoPlaylists extends SampleCatalogRepository {
  @override
  Future<Playlist?> playlist(String id) async => throw Exception('no signal');
}

/// Hands over the full list of top songs only when the test says so.
class _SlowPlaylists extends SampleCatalogRepository {
  final gate = Completer<void>();
  int asked = 0;

  @override
  Future<Playlist?> playlist(String id) async {
    asked++;
    await gate.future;
    return super.playlist(id);
  }
}

class _Silent extends SampleCatalogRepository {
  const _Silent();

  @override
  Future<ArtistProfile?> artist(String id) async => const ArtistProfile(
    artist: Artist(id: 'cage', name: 'Cage'),
    similar: [Artist(id: 'halden', name: 'Halden')],
  );
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back').last);
  await tester.pumpAndSettle();
}

/// The phone's own Back, for when the page is scrolled down.
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows an artist with their songs, releases and playlists', (
    tester,
  ) async {
    await pumpApp(tester, location: _kiteTheory);

    expect(find.text('Kite Theory'), findsWidgets);
    expect(find.text('640K monthly audience'), findsOneWidget);
    expect(find.text('Top songs'), findsOneWidget);
    expect(find.text('Singles & EPs'), findsOneWidget);
    await scrollTo(tester, find.text('Featured on'));
    expect(find.text('Late night indie'), findsOneWidget);
    await scrollTo(tester, find.text('Fans might also like'));
    expect(find.text('Mira Vale'), findsOneWidget);
  });

  testWidgets('Show all opens all top songs, and Back returns', (tester) async {
    await pumpApp(tester, location: _kiteTheory);
    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();
    expect(find.text('2 songs, by Kite Theory'), findsOneWidget);
    expect(find.text('Long Way Round'), findsOneWidget);

    await _back(tester);
    expect(find.text('640K monthly audience'), findsOneWidget);
  });

  testWidgets('playing queues all top songs, not just those shown', (
    tester,
  ) async {
    final app = await pumpApp(tester, location: _kiteTheory);
    await tester.tap(find.byTooltip('Play top songs'));
    await tester.pumpAndSettle();

    expect(app.playback.current.track, SampleCatalog.slowFerry);
    expect(app.playback.current.queue, const [
      SampleCatalog.slowFerry,
      SampleCatalog.longWayRound,
    ]);
  });

  testWidgets('without the full list, plays the songs shown', (tester) async {
    final app = await pumpApp(
      tester,
      location: _kiteTheory,
      catalog: _NoPlaylists(),
    );
    await tester.tap(find.byTooltip('Play top songs'));
    await tester.pumpAndSettle();

    expect(app.playback.current.queue, const [SampleCatalog.slowFerry]);
  });

  testWidgets('asks for the full list once, however often you tap', (
    tester,
  ) async {
    final catalog = _SlowPlaylists();
    final app = await pumpApp(tester, location: _kiteTheory, catalog: catalog);
    await tester.tap(find.byTooltip('Play top songs'));
    await tester.pump();
    await tester.tap(find.byTooltip('Play top songs'));
    await tester.pump();
    expect(catalog.asked, 1);

    catalog.gate.complete();
    await tester.pumpAndSettle();
    expect(app.playback.current.track, SampleCatalog.slowFerry);
  });

  testWidgets('one artist leads to the next, and Back retraces every step', (
    tester,
  ) async {
    await pumpApp(tester, location: _kiteTheory);
    await scrollTo(tester, find.text('Mira Vale'));
    await tester.tap(find.text('Mira Vale'));
    await tester.pumpAndSettle();
    expect(find.text('1.2M monthly audience'), findsOneWidget);

    await scrollTo(tester, find.text('Slow mornings'));
    await tester.tap(find.text('Slow mornings'));
    await tester.pumpAndSettle();
    expect(find.text('3 songs, by YouTube Music'), findsOneWidget);

    await _systemBack(tester);
    expect(find.text('3 songs, by YouTube Music'), findsNothing);
    expect(find.text('Slow mornings'), findsOneWidget);
    await _systemBack(tester);
    // Only now is there a way to Mira Vale again.
    expect(find.text('Mira Vale'), findsOneWidget);
    await _systemBack(tester);
    expect(find.text('Popular right now'), findsOneWidget);
  });

  testWidgets('a tab keeps the artist it was showing', (tester) async {
    await pumpApp(tester, location: _kiteTheory);
    await scrollTo(tester, find.text('Mira Vale'));
    await tester.tap(find.text('Mira Vale'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Library').last);
    await tester.pumpAndSettle();
    expect(find.text('1.2M monthly audience'), findsNothing);

    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();
    expect(find.text('1.2M monthly audience'), findsOneWidget);
  });

  testWidgets('a failure can be retried', (tester) async {
    final catalog = _FlakyCatalog();
    await pumpApp(tester, location: _kiteTheory, catalog: catalog);
    expect(find.text("Couldn't load music."), findsOneWidget);

    catalog.online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('640K monthly audience'), findsOneWidget);
  });

  testWidgets('an artist without a page says so', (tester) async {
    await pumpApp(tester, location: '/search/artist/nope');
    expect(
      find.text("This artist doesn't have a page on YouTube Music."),
      findsOneWidget,
    );

    await _back(tester);
    expect(find.text('Popular right now'), findsOneWidget);
  });

  testWidgets('an artist without songs says so, and still leads on', (
    tester,
  ) async {
    await pumpApp(tester, location: _kiteTheory, catalog: const _Silent());

    expect(find.text('Cage'), findsOneWidget);
    expect(find.text('There are no songs here.'), findsOneWidget);
    expect(find.byTooltip('Play top songs'), findsNothing);
    expect(find.text('Halden'), findsOneWidget);
  });
}
