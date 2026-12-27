import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/youtube_music/music_parser.dart';
import 'package:music_player/domain/models/artist.dart';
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

  test('reads only official videos from a search for videos', () {
    final page = musicFixture('search_videos');
    final videos = parseOfficialVideos(page);

    expect(
      [for (final v in videos) v.title],
      [
        'Chann (From "Udta Teer")',
        'Dhun (Movie: Saiyaara)',
        'Phir Aur Kya Chahiye',
        'Raabta (Kehte Hain Khuda Ne)',
        'Tumse Bhi Zyada',
      ],
    );
    expect(videos.every((v) => v.isVideo), isTrue);
    // Uploads and a label's mix are music too, but not official videos.
    expect(parseTracks(page), hasLength(8));
  });

  test('reads who made a video, and its length', () {
    final video = parseOfficialVideos(musicFixture('search_videos')).first;

    expect(video.artist, 'Amitabh Bhattacharya, Arijit Singh & Sachin-Jigar');
    expect(
      [for (final a in video.artists) a.name],
      ['Amitabh Bhattacharya', 'Arijit Singh', 'Sachin-Jigar'],
    );
    expect(video.length, const Duration(minutes: 3, seconds: 10));
    expect(video.artworkUrl, startsWith('https://i.ytimg.com/'));
  });

  test('finds no official videos among songs', () {
    expect(parseOfficialVideos(musicFixture('search_songs')), isEmpty);
    expect(parseOfficialVideos(musicFixture('search_nothing')), isEmpty);
  });

  test('knows which artists made a song', () {
    const daftPunk = Artist(id: 'UCRr1xG_2WIDs18a6cIiCxeA', name: 'Daft Punk');
    final songs = parseTracks(musicFixture('search_songs'));

    expect(songs.first.artists, const [
      daftPunk,
      Artist(id: 'UCWhpbdGLnR8XtXLr0yl2nYA', name: 'Julian Casablancas'),
    ]);
    // Not its album, which is linked right behind.
    expect(songs[1].artists, const [daftPunk]);
    expect(parseTracks(musicFixture('radio')).first.artists, const [daftPunk]);
  });

  test('an artist without a page is only a name', () {
    final song = parseTracks({
      'contents': [_row(byline: 'Someone')],
    }).single;

    expect(song.artist, 'Someone');
    expect(song.artists, isEmpty);
  });

  test("gives an album's songs its artist when they name none", () {
    const artist = Artist(id: 'UC1', name: 'Someone');
    final song = parseTracks(
      {
        'contents': [_row(byline: '')],
      },
      artist: 'Someone',
      artists: const [artist],
    ).single;

    expect(song.artists, const [artist]);
  });

  test('reads artists from a search', () {
    final artists = parseArtists(musicFixture('search_artists'));

    expect(artists, hasLength(5));
    expect(artists.first.id, 'UCRr1xG_2WIDs18a6cIiCxeA');
    expect(artists.first.name, 'Daft Punk');
    expect(artists.first.description, '72.2M monthly audience');
    // Artists' photos are wide, so they have to be cropped to a square.
    expect(artists.first.artworkUrl, endsWith('=w544-h544-p-l90-rj'));
  });

  test('does not take a song or a playlist for an artist', () {
    expect(parseArtists(musicFixture('search_songs')), isEmpty);
    expect(parseArtists(musicFixture('search_playlists')), isEmpty);
  });

  group("an artist's page", () {
    test('says who it is', () {
      final artist = parseArtistProfile(musicFixture('artist'), 'UC1')!.artist;

      expect(artist.id, 'UC1');
      expect(artist.name, 'Daft Punk');
      expect(artist.description, '72.2M monthly audience');
      expect(artist.artworkUrl, endsWith('=w544-h544-p-l90-rj'));
    });

    test('counts subscribers when it has no audience', () {
      final page = musicFixture('artist');
      ((page['header']! as Map)['musicImmersiveHeaderRenderer'] as Map).remove(
        'monthlyListenerCount',
      );

      expect(
        parseArtistProfile(page, 'UC1')!.artist.description,
        '7.24M subscribers',
      );
    });

    test('has their top songs, and where the rest are', () {
      final profile = parseArtistProfile(musicFixture('artist'), 'UC1')!;

      expect(profile.topSongs, hasLength(5));
      expect(
        profile.topSongs.first.title,
        'Instant Crush (feat. Julian Casablancas)',
      );
      expect(profile.topSongs.first.artists, hasLength(2));
      expect(profile.topSongsId, 'OLAK5uy_lNVBcjNtiCwq-n95uoxJ-Gd4vsfMkyZNs');
    });

    test('has albums and playlists, but no videos', () {
      final profile = parseArtistProfile(musicFixture('artist'), 'UC1')!;

      expect(
        [for (final shelf in profile.shelves) shelf.title],
        ['Albums', 'Singles & EPs', 'Featured on', 'Playlists by Daft Punk'],
      );
      expect(
        profile.shelves.first.playlists.first.name,
        'Random Access Memories (Drumless Edition)',
      );
    });

    test('has similar artists', () {
      final similar = parseArtistProfile(
        musicFixture('artist'),
        'UC1',
      )!.similar;

      expect([for (final a in similar) a.name], ['White Town', 'Bag Raiders']);
      expect(similar.first.id, 'UCjct1Am9Wi9tB076rIBrlMg');
      expect(similar.first.description, '17.5K subscribers');
      expect(similar.first.artworkUrl, isNotNull);
    });

    test('without songs or albums is still a page', () {
      final page = musicFixture('artist')..remove('contents');
      final profile = parseArtistProfile(page, 'UC1')!;

      expect(profile.artist.name, 'Daft Punk');
      expect(profile.hasMusic, isFalse);
      expect(profile.topSongsId, isNull);
    });
  });

  test('reads playlists from a search', () {
    final playlists = parsePlaylists(musicFixture('search_playlists'));
    final first = playlists.first;

    expect(first.id, 'RDCLAK5uy_n20FRYQXNt1p1wS55Nj2r14IouO5weaYU');
    expect(first.name, 'Presenting Daft Punk');
    expect(first.description, 'YouTube Music • 25 songs');
    expect(first.artworkUrl, endsWith('=w544-h544-l90-rj'));
    expect(first.source, PlaylistSource.youtubeMusic);
    expect(playlists, hasLength(2));
  });

  test('does not take a song in a search for a playlist', () {
    expect(parsePlaylists(musicFixture('search_songs')), isEmpty);
    expect(parsePlaylists(musicFixture('search_nothing')), isEmpty);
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
    expect(header.author, 'YouTube Music');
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
    expect(header.author, isEmpty);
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
      expect(parsePlaylists(answer), isEmpty);
      expect(parseArtists(answer), isEmpty);
      expect(parseArtistProfile(answer, 'UC1'), isNull);
      expect(parseHeader(answer), isNull);
      expect(parseContinuation(answer), isNull);
    }
  });
}
