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

  test('home lists follow the design', () async {
    expect(_titles(await catalog.newReleases()), [
      'Salt on the Window',
      'Monsoon Radio',
      'Slow Ferry',
      'Long Way Round',
    ]);
    expect(_titles(await catalog.recentlyPlayed()), [
      'Night Bus 42',
      'Paper Lanterns',
      'Monsoon Radio',
      'Low Sun',
    ]);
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
