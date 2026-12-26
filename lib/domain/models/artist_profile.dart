import 'package:equatable/equatable.dart';

import 'artist.dart';
import 'playlist.dart';
import 'track.dart';

/// An artist with what there is to hear from them.
class ArtistProfile extends Equatable {
  const ArtistProfile({
    required this.artist,
    this.topSongs = const [],
    this.topSongsId,
    this.shelves = const [],
    this.similar = const [],
  });

  final Artist artist;

  /// Their few most played songs, best first.
  final List<Track> topSongs;

  /// The playlist with all their top songs, or null if [topSongs] is all.
  final String? topSongsId;

  /// Albums and playlists, by kind and without their songs.
  final List<PlaylistShelf> shelves;
  final List<Artist> similar;

  bool get hasMusic => topSongs.isNotEmpty || shelves.isNotEmpty;

  @override
  List<Object?> get props => [artist, topSongs, topSongsId, shelves, similar];
}
