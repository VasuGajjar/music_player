part of 'playlist_cubit.dart';

class PlaylistState extends Equatable {
  const PlaylistState({
    this.playlist,
    this.isAdded = false,
    this.isMissing = false,
  });

  /// Null until found.
  final Playlist? playlist;

  /// Whether a YouTube Music playlist is in the library.
  final bool isAdded;

  /// Whether there is no such playlist.
  final bool isMissing;

  @override
  List<Object?> get props => [playlist, isAdded, isMissing];
}
