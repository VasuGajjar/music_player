import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playlist.dart';

import '../../helpers/pump_app.dart';

/// Fails until [online] is set, like a phone with no signal.
class _FlakyCatalog extends SampleCatalogRepository {
  bool online = false;

  @override
  Future<List<Playlist>> newReleases() async =>
      online ? super.newReleases() : throw Exception('no signal');
}

void main() {
  testWidgets('online, shows discovery shelves and recent songs', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('New on YouTube Music'), findsOneWidget);
    expect(find.text('Playlists by YouTube Music'), findsOneWidget);
    await scrollTo(tester, find.text('Night Bus 42'));
    expect(find.text('Played recently'), findsOneWidget);
  });

  testWidgets('offline, shows only what is on the phone', (tester) async {
    await pumpApp(tester, offline: true);

    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Ready to play'), findsOneWidget);
    expect(find.text('New on YouTube Music'), findsNothing);
    expect(find.text('Second Storey'), findsOneWidget);
    expect(find.text('Monsoon Radio'), findsNothing);
  });

  testWidgets('"Go online" brings the shelves back', (tester) async {
    await pumpApp(tester, offline: true);
    await tester.tap(find.text('Go online'));
    await tester.pumpAndSettle();

    expect(find.text("You're offline"), findsNothing);
    expect(find.text('New on YouTube Music'), findsOneWidget);
  });

  testWidgets('offline with nothing saved says what to do', (tester) async {
    await pumpApp(tester, offline: true, downloads: []);

    expect(
      find.text('Nothing saved yet. Go online and save a few songs.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed load can be retried', (tester) async {
    final catalog = _FlakyCatalog();
    await pumpApp(tester, catalog: catalog);
    expect(find.text("Couldn't load music."), findsOneWidget);
    expect(find.text('Late drive'), findsOneWidget);
    // The phone knows this by itself.
    expect(find.text('Night Bus 42'), findsOneWidget);

    catalog.online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('New on YouTube Music'), findsOneWidget);
  });

  testWidgets('a new release opens, and Back returns to Home', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.text('Monsoon Radio').first);
    await tester.pumpAndSettle();
    expect(find.text('1 song, Single • Arun and the Tides'), findsOneWidget);

    await tester.tap(find.byTooltip('Play playlist'));
    await tester.pumpAndSettle();
    expect(app.playback.current.track, SampleCatalog.monsoonRadio);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('New on YouTube Music'), findsOneWidget);
  });

  testWidgets('a song moves to the top of "Played recently" when played', (
    tester,
  ) async {
    final app = await pumpApp(tester, recentlyPlayed: []);
    await scrollTo(tester, find.text('Songs you play will show up here.'));

    await app.playback.play(SampleCatalog.slowFerry);
    await tester.pumpAndSettle();
    expect(find.text('Songs you play will show up here.'), findsNothing);
    expect(app.history.current, [SampleCatalog.slowFerry]);
  });

  testWidgets('tiles open saved songs and playlists', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Saved on phone'));
    await tester.pumpAndSettle();
    expect(find.text('4 songs ready offline'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Late drive'));
    await tester.pumpAndSettle();
    expect(find.text('5 songs, with Riya and Dev'), findsOneWidget);
  });

  testWidgets('a very long playlist name does not break its tile', (
    tester,
  ) async {
    final long = await _libraryWithName('Very long name ' * 14);
    await pumpApp(tester, library: long, size: smallPhone);

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.textContaining('Very long name')).height,
      lessThan(60),
    );
  });

  testWidgets('going offline while Home is open swaps the shelves for saved '
      'songs', (tester) async {
    final app = await pumpApp(tester);
    expect(find.text('New on YouTube Music'), findsOneWidget);

    await app.settings.setOffline(true);
    await tester.pumpAndSettle();

    expect(find.text('New on YouTube Music'), findsNothing);
    expect(find.text('Ready to play'), findsOneWidget);
  });
}

Future<Library> _libraryWithName(String name) async {
  final playlist = SampleCatalog.library.own.first;
  return Library(own: [playlist.copyWith(name: name)]);
}
