part of 'playlist_cubit.dart';

class PlaylistState extends Equatable {
  const PlaylistState({
    this.playlist,
    this.isAdded = false,
    this.isMissing = false,
    this.hasFailed = false,
  });

  /// Null until found.
  final Playlist? playlist;

  /// Whether a YouTube Music playlist is in the library.
  final bool isAdded;

  /// Whether there is no such playlist.
  final bool isMissing;

  /// Whether it couldn't be loaded, and may be there.
  final bool hasFailed;

  @override
  List<Object?> get props => [playlist, isAdded, isMissing, hasFailed];
}
