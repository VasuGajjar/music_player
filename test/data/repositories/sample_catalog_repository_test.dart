import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/domain/models/track.dart';

List<String> _titles(List<Track> tracks) => [for (final t in tracks) t.title];

void main() {
  const catalog = SampleCatalogRepository();

  test('search matches mood', () async {
    expect(_titles(await catalog.search('rain')), [
      'Monsoon Radio',
      'Salt on the Window',
    ]);
  });

  test('search matches artist, ignoring case and outer spaces', () async {
    expect(_titles(await catalog.search('  MIRA vale ')), [
      'Paper Lanterns',
      'Low Sun',
    ]);
  });

  test('search with no match is empty', () async {
    expect(await catalog.search('zzz'), isEmpty);
  });

  test('only a search for videos finds them', () async {
    expect(await catalog.search('tin roof'), isEmpty);
    expect(_titles(await catalog.searchVideos(' TIN roof')), ['Tin Roof']);
    expect(await catalog.searchVideos('zzz'), isEmpty);
  });

  test('home lists follow the design', () async {
    final releases = await catalog.newReleases();
    expect(
      [for (final p in releases) p.name],
      ['Salt on the Window', 'Monsoon Radio', 'Slow Ferry', 'Long Way Round'],
    );
  });

  test('curated playlists come from YouTube Music', () async {
    final playlists = await catalog.curatedPlaylists();

    expect(
      [for (final p in playlists) p.name],
      ['Monsoon evenings', 'Late night indie', 'Slow mornings'],
    );
    expect(playlists.every((p) => !p.isOwn), isTrue);
  });
}
