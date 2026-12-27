import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/data/repositories/youtube_catalog_repository.dart';
import 'package:music_player/data/services/youtube_music/innertube_client.dart';
import 'package:music_player/domain/models/artist.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/track.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/tracks.dart';

/// What tells the two searches for playlists apart.
const _byYouTubeMusic = 'EgeKAQQoADgBagwQDhAKEAMQBBAJEAU%3D';
const _byListeners = 'EgeKAQQoAEABagwQDhAKEAMQBBAJEAU%3D';

void main() {
  late List<Map<String, Object?>> requests;
  late DateTime now;

  /// A catalogue in front of a server that answers page [answers], by page id,
  /// query, continuation or song. A search can also be told by its filter.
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
      final answer = answers[body['params']] ?? answers[asked];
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

  test('searches official videos, without hour-long loops', () async {
    final catalogue = catalogueOf({
      'arijit singh': musicFixtureText('search_videos'),
    });
    final videos = await catalogue.searchVideos('arijit singh');

    expect(
      [for (final v in videos) v.title],
      [
        'Chann (From "Udta Teer")',
        'Dhun (Movie: Saiyaara)',
        'Raabta (Kehte Hain Khuda Ne)',
        'Tumse Bhi Zyada',
      ],
    );
    expect(requests.single['params'], 'EgWKAQIQAWoMEA4QChADEAQQCRAF');
  });

  test('leaves out videos without a length, such as live streams', () async {
    final catalogue = catalogueOf({
      'dhun': musicFixtureText('search_videos').replaceAll('"3:33"', '"LIVE"'),
    });
    final videos = await catalogue.searchVideos('dhun');

    expect(videos, hasLength(3));
    expect(videos.any((v) => v.title.startsWith('Dhun')), isFalse);
  });

  test('lists the same video by the same artist once', () async {
    final page = musicFixtureText('search_videos');
    // Uploaded a second time, each gets another id.
    final again = page.replaceAll('"videoId": "', '"videoId": "again-');
    final catalogue = catalogueOf({
      'arijit singh': '{"first": $page, "second": $again}',
    });
    final videos = await catalogue.searchVideos('arijit singh');

    expect(videos, hasLength(4));
    expect(videos.any((v) => v.id.startsWith('again-')), isFalse);
  });

  test('searches playlists, apart by who made them', () async {
    final catalogue = catalogueOf({
      _byYouTubeMusic: musicFixtureText('search_playlists'),
      _byListeners: musicFixtureText('search_listeners_playlists'),
    });
    final shelves = await catalogue.searchPlaylists('arijit singh');

    expect(
      [for (final s in shelves) s.title],
      ['By YouTube Music', 'By listeners'],
    );
    expect(shelves.first.playlists.first.name, 'Presenting Daft Punk');
    expect(
      shelves.last.playlists.first.name,
      'Arijit Singh Sad Songs Collection',
    );
    expect({for (final r in requests) r['query']}, {'arijit singh'});
  });

  test('leaves out who made no matching playlist', () async {
    final catalogue = catalogueOf({
      _byYouTubeMusic: musicFixtureText('search_nothing'),
      _byListeners: musicFixtureText('search_listeners_playlists'),
    });
    final shelves = await catalogue.searchPlaylists('arijit singh');

    expect(shelves.single.title, 'By listeners');
  });

  test('searches artists only', () async {
    final catalogue = catalogueOf({
      'daft punk': musicFixtureText('search_artists'),
    });
    final artists = await catalogue.searchArtists('daft punk');

    expect(artists.first.name, 'Daft Punk');
    expect(requests.single['params'], 'EgWKAQIgAWoMEA4QChADEAQQCRAF');
  });

  test("opens an artist's page", () async {
    final catalogue = catalogueOf({'UC1': musicFixtureText('artist')});
    final profile = (await catalogue.artist('UC1'))!;

    expect(profile.artist.name, 'Daft Punk');
    expect(profile.topSongs, hasLength(5));
  });

  test('knows an artist that is not there from a failure', () async {
    final catalogue = catalogueOf({'UCgone': '{}'});

    expect(await catalogue.artist('UCgone'), isNull);
    await expectLater(
      catalogue.artist('UCother'),
      throwsA(isA<MusicServiceException>()),
    );
  });

  group('whose song it is', () {
    Track by(String artist, {List<Artist> artists = const []}) => Track(
      id: 'x',
      title: 'Song',
      artist: artist,
      cover: CoverStyle.bus,
      artists: artists,
    );

    test('is known without asking when the song says', () async {
      const artist = Artist(id: 'UC1', name: 'Daft Punk');
      final artists = await catalogueOf(
        {},
      ).artistsOf(by('Daft Punk', artists: const [artist]));

      expect(artists, const [artist]);
      expect(requests, isEmpty);
    });

    test('is looked up by name for songs saved long ago', () async {
      final catalogue = catalogueOf({
        'daft punk': musicFixtureText('search_artists'),
      });
      final artists = await catalogue.artistsOf(by('daft punk'));

      expect(artists.single.id, 'UCRr1xG_2WIDs18a6cIiCxeA');
    });

    test('can be several artists', () async {
      const credit = 'Kavinsky, Nobody Known & The Weeknd';
      final catalogue = catalogueOf({
        credit: musicFixtureText('search_artists'),
      });
      final artists = await catalogue.artistsOf(by(credit));

      expect([for (final a in artists) a.name], ['Kavinsky', 'The Weeknd']);
    });

    test('is nobody rather than somebody with another name', () async {
      final catalogue = catalogueOf({
        'Daft': musicFixtureText('search_artists'),
        'Various Artists': musicFixtureText('search_nothing'),
      });

      expect(await catalogue.artistsOf(by('Daft')), isEmpty);
      expect(await catalogue.artistsOf(by('Various Artists')), isEmpty);
      expect(await catalogue.artistsOf(by('')), isEmpty);
    });
  });

  test("says who made a listener's playlist", () async {
    final catalogue = catalogueOf({
      'VLlong': musicFixtureText('long_playlist'),
      'continuation': musicFixtureText('album_songs'),
    });
    final playlist = (await catalogue.playlist('long'))!;

    expect(playlist.description, 'by Michael Jurick');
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
