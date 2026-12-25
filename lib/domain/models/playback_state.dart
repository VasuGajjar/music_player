import 'package:equatable/equatable.dart';

import 'track.dart';

class PlaybackState extends Equatable {
  const PlaybackState({
    this.track,
    this.playing = false,
    this.position = Duration.zero,
    this.queue = const [],
    this.sourcePlaylistId,
  });

  /// The song in the player, or null before anything has been played.
  final Track? track;
  final bool playing;
  final Duration position;
  final List<Track> queue;

  /// The playlist the queue came from, if it came from one.
  final String? sourcePlaylistId;

  PlaybackState copyWith({Track? track, bool? playing, Duration? position}) =>
      PlaybackState(
        track: track ?? this.track,
        playing: playing ?? this.playing,
        position: position ?? this.position,
        queue: queue,
        sourcePlaylistId: sourcePlaylistId,
      );

  @override
  List<Object?> get props => [
    track,
    playing,
    position,
    queue,
    sourcePlaylistId,
  ];
}
