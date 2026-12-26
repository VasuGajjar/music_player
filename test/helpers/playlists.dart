import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/playlist.dart';

import 'tracks.dart';

/// A playlist with throwaway [songs], for tests that don't care about more.
Playlist playlist(
  String id, {
  String? name,
  List<String> songs = const [],
  bool own = true,
}) => Playlist(
  id: id,
  name: name ?? 'Playlist $id',
  cover: CoverStyle.salt,
  source: own ? PlaylistSource.own : PlaylistSource.youtubeMusic,
  entries: [
    for (final song in songs)
      PlaylistEntry(track: track(song), addedBy: own ? 'you' : null),
  ],
);

/// The ids of the songs on [playlist], in order.
List<String> songsOf(Playlist playlist) => [
  for (final track in playlist.tracks) track.id,
];
