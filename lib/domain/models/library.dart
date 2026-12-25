import 'package:equatable/equatable.dart';

import 'playlist.dart';

/// Everything the user has collected.
class Library extends Equatable {
  const Library({
    this.own = const [],
    this.added = const [],
    this.likedTrackIds = const {},
  });

  /// Playlists the user made, newest first.
  final List<Playlist> own;

  /// YouTube Music playlists the user added.
  final List<Playlist> added;

  final Set<String> likedTrackIds;

  Library copyWith({
    List<Playlist>? own,
    List<Playlist>? added,
    Set<String>? likedTrackIds,
  }) => Library(
    own: own ?? this.own,
    added: added ?? this.added,
    likedTrackIds: likedTrackIds ?? this.likedTrackIds,
  );

  @override
  List<Object?> get props => [own, added, likedTrackIds];
}
