import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/data/repositories/youtube_catalog_repository.dart';
import 'package:music_player/data/services/youtube_music/innertube_client.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/tracks.dart';

void main() {
  late List<Map<String, Object?>> requests;
  late DateTime now;

  /// A catalogue in front of a server that answers page [answers], by page id,
  /// query, continuation or song.
  YouTubeCatalogRepository catalogueOf(Map<String, String> answers) {
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, Object?>;
      requests.add(body);
      expect(request.url.host, 'music.youtube.com');
      final asked =
          body['browseId'] ??
          body['query'] ??
          body['videoId'] ??
          (body.containsKey('continuation') ? 'continuation' : null);
      final answer = answers[asked];
      return answer == null
          ? http.Response('{}', 404)
          : http.Response.bytes(utf8.encode(answer), 200);
    });
    return YouTubeCatalogRepository(
      InnerTubeClient(client, now: () => now),
      now: () => now,
    );
  }

  setUp(() {
    requests = [];
    now = DateTime.utc(2026, 12, 25, 12);
  });

  test('asks as the website of the day, for songs only', () async {
    final catalogue = catalogueOf({
      'daft punk': musicFixtureText('search_songs'),
    });
    final songs = await catalogue.search('daft punk');

    expect(songs, hasLength(4));
    final client = (requests.single['context']! as Map)['client'] as Map;
    expect(client['clientName'], 'WEB_REMIX');
    expect(client['clientVersion'], '1.20261225.01.00');
    expect(requests.single['params'], 'EgWKAQIIAWoMEA4QChADEAQQCRAF');
  });

  test('drops videos that slip into a search', () async {
    final catalogue = catalogueOf({'rain': musicFixtureText('playlist')});
    final songs = await catalogue.search('rain');

    expect(songs, hasLength(4));
    expect(songs.any((t) => t.isVideo), isFalse);
  });

  test('puts the videos of a playlist below its songs', () async {
    final catalogue = catalogueOf({
      'VLmix': musicFixtureText('playlist'),
      'continuation': musicFixtureText('album_songs'),
    });
    final playlist = (await catalogue.playlist('mix'))!;

    expect(playlist.name, 'Jazz Christmas');
    expect(playlist.id, 'mix');
    expect(playlist.tracks.map((t) => t.isVideo), [
      // Four songs here, and one from the second page.
      ...List.filled(5, false),
      ...List.filled(8, true),
    ]);
  });

  test('stops after five pages of an endless playlist', () async {
    final catalogue = catalogueOf({
      'VLlong': musicFixtureText('playlist'),
      'continuation': musicFixtureText('long_playlist_page_2'),
    });
    await catalogue.playlist('long');

    expect(requests, hasLength(5));
  });

  test("lists an album's songs, not its videos", () async {
    final catalogue = catalogueOf({
      'MPREb_1': musicFixtureText('album'),
      'VLOLAK5uy_mH8Np3ROVZBiaWUeaBziiVybndda3jruA': musicFixtureText(
        'album_songs',
      ),
    });
    final album = (await catalogue.playlist('MPREb_1'))!;

    expect(album.id, 'MPREb_1');
    expect(album.name, 'Sheru Bhai Trance');
    expect(album.description, 'Single • 2026 • DeeJay Hemant Raj');
    expect(album.tracks.single.isVideo, isFalse);
    expect(album.tracks.single.artist, 'DeeJay Hemant Raj');
  });

  test('knows a playlist that is not there from a failure', () async {
    final catalogue = catalogueOf({'VLgone': '{}'});
    expect(await catalogue.playlist('gone'), isNull);
    await expectLater(
      catalogue.playlist('other'),
      throwsA(isA<MusicServiceException>()),
    );
  });

  test('gets moods and new releases from one page', () async {
    final catalogue = catalogueOf({
      'FEmusic_explore': musicFixtureText('explore'),
    });
    final (moods, releases) = await (
      catalogue.moods(),
      catalogue.newReleases(),
    ).wait;

    expect(moods, isNotEmpty);
    expect({for (final m in moods) m.cover}, hasLength(moods.length));
    expect(releases.every((p) => p.id.startsWith('MPREb_')), isTrue);
    expect(requests, hasLength(1));
  });

  test('asks again after half an hour, or a failure', () async {
    final answers = <String, String>{};
    final catalogue = catalogueOf(answers);
    await expectLater(catalogue.moods(), throwsException);
    answers['FEmusic_explore'] = musicFixtureText('explore');
    expect(await catalogue.moods(), isNotEmpty);
    now = now.add(const Duration(minutes: 29));
    await catalogue.moods();
    expect(requests, hasLength(2));
    now = now.add(const Duration(minutes: 2));
    await catalogue.moods();
    expect(requests, hasLength(3));
  });

  test('shows the playlists of a mood by kind', () async {
    final catalogue = catalogueOf({
      'FEmusic_explore': musicFixtureText('explore'),
      'FEmusic_moods_and_genres_category': musicFixtureText('mood'),
    });
    final mood = (await catalogue.moods()).first;
    final shelves = await catalogue.moodPlaylists(mood);

    expect(shelves.first.title, 'Coffee shop blends');
    expect(requests.last['params'], mood.id);
  });

  test('without a song shelf, takes popular songs from playlists', () async {
    // The recorded shelf is cut down to four songs, too few to use.
    final catalogue = catalogueOf({
      'FEmusic_home': musicFixtureText('home'),
      'VLRDCLAK5uy_kOeihDkxwRjMxrIyvzrY3K-iUiWeaxZhY': musicFixtureText(
        'search_songs',
      ),
    });
    await expectLater(catalogue.popular(), throwsException);
    // It went on to the second playlist, as the first had only four songs.
    expect(requests.map((r) => r['browseId']), hasLength(3));
  });

  test('suggests songs like the seed, never the seed or a video', () async {
    final radio = musicFixtureText('radio');
    final catalogue = catalogueOf({'Jb6gcoR266U': radio});
    final songs = await catalogue.suggestions(seed: track('Jb6gcoR266U'));

    expect(songs, isNotEmpty);
    expect(songs.any((t) => t.isVideo || t.id == 'Jb6gcoR266U'), isFalse);
  });
}
