import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/youtube_music/music_parser.dart';
import 'package:music_player/domain/models/playlist.dart';

import '../../../helpers/fixtures.dart';

/// A row as YouTube Music sends it, with only what the parser looks at.
Map<String, Object?> _row({
  String? id = 'x',
  String? type = 'MUSIC_VIDEO_TYPE_ATV',
  Object? title = 'Title',
  String byline = 'Artist',
}) => {
  'musicResponsiveListItemRenderer': {
    'flexColumns': [
      {
        'musicResponsiveListItemFlexColumnRenderer': {
          'text': {
            'runs': [
              {
                'text': title,
                'navigationEndpoint': {
                  'watchEndpoint': {
                    'watchEndpointMusicSupportedConfigs': {
                      'watchEndpointMusicConfig': {'musicVideoType': ?type},
                    },
                  },
                },
              },
            ],
          },
        },
      },
      {
        'musicResponsiveListItemFlexColumnRenderer': {
          'text': {
            'runs': [
              {'text': byline},
            ],
          },
        },
      },
    ],
    if (id != null) 'playlistItemData': {'videoId': id},
  },
};

void main() {
  test('reads songs from a search', () {
    final songs = parseTracks(musicFixture('search_songs'));
    final first = songs.first;

    expect(first.id, 'khnokW3Mw24');
    expect(first.title, 'Instant Crush (feat. Julian Casablancas)');
    expect(first.artist, 'Daft Punk & Julian Casablancas');
    expect(first.length, const Duration(minutes: 5, seconds: 38));
    expect(first.artworkUrl, startsWith('https://yt3.googleusercontent.com/'));
    expect(first.artworkUrl, endsWith('=w544-h544-l90-rj'));
    expect(first.isVideo, isFalse);
    expect(songs, hasLength(4));
  });

  test('tells songs from videos in a playlist', () {
    final tracks = parseTracks(musicFixture('playlist'));
    final video = tracks.firstWhere((t) => t.id == '0bhsXykXxfg');

    expect(video.isVideo, isTrue);
    expect(video.artist, 'Michael Bublé');
    expect(video.length, const Duration(minutes: 3, seconds: 28));
    expect(tracks.where((t) => t.isVideo), hasLength(8));
    expect(tracks.where((t) => !t.isVideo), hasLength(4));
  });

  test('leaves podcasts out', () {
    final shelves = parseShelves(musicFixture('explore'));
    final trending = shelves.firstWhere(
      (s) => s.link!.startsWith('VLOLAK5uy_'),
    );

    expect(trending.tracks, isNotEmpty);
    expect(trending.tracks.every((t) => t.isVideo), isTrue);
    expect(
      shelves
          .firstWhere((s) => s.link == 'FEmusic_top_non_music_audio_episodes')
          .tracks,
      isEmpty,
    );
  });

  test('reads new albums and moods from explore', () {
    final shelves = parseShelves(musicFixture('explore'));
    final albums = shelves
        .firstWhere((s) => s.link == 'FEmusic_new_releases_albums')
        .playlists;
    final moods = shelves
        .firstWhere((s) => s.link == 'FEmusic_moods_and_genres')
        .moods;

    expect(albums.first.id, startsWith('MPREb_'));
    expect(albums.first.name, 'Hard Barati Dance Song');
    expect(albums.first.description, 'Album • Preeti Jaan');
    expect(albums.first.source, PlaylistSource.youtubeMusic);
    expect(albums.first.artworkUrl, isNotNull);
    expect(moods.last.name, 'Energize');
    expect(moods.last.id, isNotEmpty);
  });

  test('reads playlists and songs from home', () {
    final shelves = parseShelves(musicFixture('home'));
    final playlist = shelves.expand((s) => s.playlists).first;

    expect(playlist.id, startsWith('RDCLAK5uy_'));
    expect(playlist.name, isNotEmpty);
    expect(shelves.expand((s) => s.tracks), hasLength(4));
  });

  test('reads titled shelves of playlists for a mood', () {
    final shelves = parseShelves(musicFixture('mood'));

    expect(shelves.first.title, 'Coffee shop blends');
    expect(shelves.every((s) => s.playlists.isNotEmpty), isTrue);
  });

  test('reads what a playlist page says about the playlist', () {
    final header = parseHeader(musicFixture('playlist'))!;

    expect(header.title, 'Jazz Christmas');
    expect(header.artworkUrl, isNotNull);
    expect(parseContinuation(musicFixture('playlist')), isNotEmpty);
  });

  test('reads further pages of a long playlist', () {
    final page = musicFixture('long_playlist_page_2');

    expect(parseTracks(page), hasLength(4));
    expect(parseContinuation(page), isNotEmpty);
    expect(parseContinuation(musicFixture('album_songs')), isNull);
  });

  test("finds an album's artist and audio list", () {
    final album = musicFixture('album');
    final header = parseHeader(album)!;

    expect(header.title, 'Sheru Bhai Trance');
    expect(header.artist, 'DeeJay Hemant Raj');
    expect(parseAudioPlaylistId(album), startsWith('OLAK5uy_'));
    expect(parseTracks(musicFixture('album_songs')).single.isVideo, isFalse);
  });

  test('reads a radio queue', () {
    final tracks = parseTracks(musicFixture('radio'));
    final song = tracks.firstWhere(
      (t) => t.title == 'Harder, Better, Faster, Stronger',
    );

    expect(song.artist, 'Daft Punk');
    expect(song.length, isNotNull);
    expect(song.artworkUrl, isNotNull);
    expect(tracks.where((t) => t.isVideo), hasLength(1));
  });

  test('skips rows it cannot make sense of', () {
    final tracks = parseTracks({
      'contents': [
        _row(id: 'good'),
        _row(id: null),
        _row(id: 'untitled', title: null),
        _row(id: 'untyped', type: null),
        _row(id: 'odd', title: {'surprise': true}),
        {'musicResponsiveListItemRenderer': 'not even a map'},
        _row(id: '../../escape'),
        _row(id: 'also_good'),
      ],
    });
    expect(tracks.map((t) => t.id), ['good', 'also_good']);
  });

  test('skips songs that YouTube Music shows greyed out', () {
    final row = _row();
    (row['musicResponsiveListItemRenderer']!
            as Map<String, Object?>)['musicItemRendererDisplayPolicy'] =
        'MUSIC_ITEM_RENDERER_DISPLAY_POLICY_GREY_OUT';
    expect(
      parseTracks({
        'contents': [row],
      }),
      isEmpty,
    );
  });

  test('lists a song once, even if a playlist repeats it', () {
    final tracks = parseTracks({
      'contents': [_row(id: 'a'), _row(id: 'b'), _row(id: 'a')],
    });
    expect(tracks.map((t) => t.id), ['a', 'b']);
  });

  test('gives a song the same cover every time', () {
    final once = parseTracks({
      'contents': [_row(id: 'khnokW3Mw24')],
    }).single;
    final again = parseTracks(musicFixture('search_songs')).first;
    expect(once.cover, again.cover);
  });

  test('makes nothing of an unexpected answer', () {
    for (final answer in <Map<String, Object?>>[
      {},
      {'contents': null},
      {'contents': 'maintenance'},
    ]) {
      expect(parseTracks(answer), isEmpty);
      expect(parseShelves(answer), isEmpty);
      expect(parseHeader(answer), isNull);
      expect(parseContinuation(answer), isNull);
    }
  });
}
