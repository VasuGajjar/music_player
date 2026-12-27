import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/json_models.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/artist.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/download.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/loop_mode.dart';
import 'package:music_player/domain/models/playback_state.dart';
import 'package:music_player/domain/models/playlist.dart';
import 'package:music_player/domain/models/settings.dart';
import 'package:music_player/domain/models/track.dart';

/// Through text and back, as it goes through a file.
Object? _throughText(Object? json) => jsonDecode(jsonEncode(json));

void main() {
  const video = Track(
    id: 'v',
    title: 'Live',
    artist: 'Someone',
    cover: CoverStyle.bus,
    artworkUrl: 'https://art.test/v',
    isVideo: true,
    artists: [Artist(id: 'UC1', name: 'Someone')],
  );

  test('tracks come back the same', () {
    for (final track in [SampleCatalog.lowSun, video]) {
      expect(trackFromJson(_throughText(trackToJson(track))), track);
    }
  });

  test('a library comes back the same', () {
    final library = Library(
      own: SampleCatalog.library.own,
      added: const [
        Playlist(
          id: 'RDCLAK5uy_x',
          name: 'Mix',
          cover: CoverStyle.salt,
          source: PlaylistSource.youtubeMusic,
          description: 'Album • Someone',
          artworkUrl: 'https://art.test/p',
          friendsCanAdd: false,
          requiresSignIn: true,
          entries: [PlaylistEntry(track: video)],
        ),
      ],
      likedTrackIds: const {'a', 'b'},
    );
    expect(libraryFromJson(_throughText(libraryToJson(library))), library);
  });

  test('settings, history and downloads come back the same', () {
    const settings = Settings(offline: true, wifiOnly: false);
    expect(settingsFromJson(_throughText(settingsToJson(settings))), settings);

    final tracks = [SampleCatalog.lowSun, video];
    expect(tracksFromJson(_throughText(tracksToJson(tracks))), tracks);

    const downloads = [
      Download(track: SampleCatalog.lowSun, percent: 100, megabytes: 4),
      Download(track: video, percent: 30, hasFailed: true),
    ];
    expect(
      downloadsFromJson(_throughText(downloadsToJson(downloads))),
      downloads,
    );
  });

  test('the player comes back with its song, place and queue', () {
    const player = PlaybackState(
      track: SampleCatalog.lowSun,
      position: Duration(seconds: 9),
      queue: [video, SampleCatalog.lowSun],
      sourcePlaylistId: 'mix',
      loop: LoopMode.off,
    );
    expect(playerFromJson(_throughText(playerToJson(player))), player);
  });

  test('a shuffled player also comes back with the order from before', () {
    const player = PlaybackState(
      track: SampleCatalog.lowSun,
      queue: [SampleCatalog.lowSun, video],
      shuffle: true,
      inOrder: [video, SampleCatalog.lowSun],
    );
    final restored = playerFromJson(_throughText(playerToJson(player)));
    expect(restored, player);
    expect(restored.inOrder, [video, SampleCatalog.lowSun]);
  });

  test('a player from before songs were kept is empty', () {
    expect(
      playerFromJson(<String, Object?>{'shuffle': true, 'loop': 'off'}),
      const PlaybackState(shuffle: true, loop: LoopMode.off),
    );
  });

  test('a loop mode that no longer exists falls back to the usual one', () {
    expect(
      playerFromJson(<String, Object?>{'shuffle': true, 'loop': 'retired'}),
      const PlaybackState(shuffle: true),
    );
  });

  test('a cover that no longer exists falls back to another', () {
    final json = trackToJson(SampleCatalog.lowSun)..['cover'] = 'retired';
    expect(trackFromJson(json).cover, CoverStyle.forId('low-sun'));
  });

  test('fields added since the file was written get their defaults', () {
    final json = trackToJson(SampleCatalog.lowSun)
      ..remove('isVideo')
      ..remove('artworkUrl')
      ..remove('artists')
      ..remove('mood');
    final track = trackFromJson(json);
    expect((track.isVideo, track.artworkUrl, track.mood), (false, null, ''));
    expect(track.artists, isEmpty);
    expect(settingsFromJson(<String, Object?>{}), const Settings());
    expect(playerFromJson(<String, Object?>{}), const PlaybackState());
  });
}
