import 'dart:math';

import 'package:equatable/equatable.dart';

import 'loop_mode.dart';
import 'track.dart';

class PlaybackState extends Equatable {
  const PlaybackState({
    this.track,
    this.playing = false,
    this.buffering = false,
    this.position = Duration.zero,
    this.queue = const [],
    this.sourcePlaylistId,
    this.shuffle = false,
    this.loop = LoopMode.queue,
    this._inOrder,
    this._loadedLength,
  });

  /// How precisely [kept] knows the place in a song that plays.
  static const _keptStep = Duration(seconds: 30);

  /// The song in the player, or null before anything has been played.
  final Track? track;

  /// Whether the song plays, or will as soon as it can.
  final bool playing;

  /// Whether the player is waiting for the song to arrive.
  final bool buffering;
  final Duration position;
  final List<Track> queue;

  /// The playlist the queue came from, if it came from one.
  final String? sourcePlaylistId;

  /// Whether queues play in a random order. [queue] is in that order already.
  final bool shuffle;
  final LoopMode loop;

  final List<Track>? _inOrder;
  final Duration? _loadedLength;

  /// The queue without the shuffling. Only up to date while [shuffle] is on.
  List<Track> get inOrder => _inOrder ?? queue;

  /// How long the song is. Null while neither the catalogue nor the player
  /// knows.
  Duration? get length => _loadedLength ?? track?.length;

  /// The rest of the queue in the order it will play. Unless [loop] is off, the
  /// queue starts over, so songs before the current one come last.
  List<Track> get upNext {
    final here = queue.indexWhere((t) => t.id == track?.id);
    final before = loop == LoopMode.off ? 0 : max(here, 0);
    return [
      for (final t in queue.skip(here + 1).followedBy(queue.take(before)))
        if (t.id != track?.id) t,
    ];
  }

  /// What the next start of the app begins with: the same, but paused. While it
  /// plays, the place in the song is a little behind, so that this doesn't change
  /// every second.
  PlaybackState get kept => PlaybackState(
    track: track,
    position: playing
        ? _keptStep * (position.inSeconds ~/ _keptStep.inSeconds)
        : position,
    queue: queue,
    sourcePlaylistId: sourcePlaylistId,
    shuffle: shuffle,
    loop: loop,
    inOrder: shuffle ? inOrder : null,
  );

  /// A change of [track] forgets the last one's length.
  PlaybackState copyWith({
    Track? track,
    bool? playing,
    bool? buffering,
    Duration? position,
    Duration? length,
    List<Track>? queue,
    bool? shuffle,
    LoopMode? loop,
    List<Track>? inOrder,
  }) => PlaybackState(
    track: track ?? this.track,
    playing: playing ?? this.playing,
    buffering: buffering ?? this.buffering,
    position: position ?? this.position,
    queue: queue ?? this.queue,
    sourcePlaylistId: sourcePlaylistId,
    shuffle: shuffle ?? this.shuffle,
    loop: loop ?? this.loop,
    inOrder: inOrder ?? _inOrder,
    loadedLength: length ?? (track == null ? _loadedLength : null),
  );

  @override
  List<Object?> get props => [
    track,
    playing,
    buffering,
    position,
    queue,
    sourcePlaylistId,
    shuffle,
    loop,
    inOrder,
    _loadedLength,
  ];
}

/// A song that wouldn't play.
class PlaybackFailure extends Equatable {
  const PlaybackFailure(this.track, {required this.gaveUp});

  final Track track;

  /// Whether playback stopped, instead of moving on to the next song.
  final bool gaveUp;

  @override
  List<Object?> get props => [track, gaveUp];
}
