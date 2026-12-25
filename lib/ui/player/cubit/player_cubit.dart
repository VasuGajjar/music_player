import 'package:equatable/equatable.dart';

import '../../../data/repositories/library_repository.dart';
import '../../../data/repositories/playback_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/playback_state.dart';
import '../../../domain/models/track.dart';
import '../../core/cubit/watching_cubit.dart';

class PlayerState extends Equatable {
  const PlayerState({
    required this.playback,
    required this.liked,
    required this.shareablePlaylistId,
  });

  final PlaybackState playback;
  final bool liked;

  /// The playlist being played, if the user owns it and may share it.
  final String? shareablePlaylistId;

  Track? get track => playback.track;
  bool get playing => playback.playing;

  /// Whether the song should be playing but hasn't arrived yet.
  bool get waiting => playback.playing && playback.buffering;
  Duration? get length => playback.length;
  Duration get position => playback.position;

  /// The rest of the queue, without the current song.
  List<Track> get upNext => [
    for (final t in playback.queue)
      if (t.id != track?.id) t,
  ];

  @override
  List<Object?> get props => [playback, liked, shareablePlaylistId];
}

/// The song in the player, wherever in the app it is shown.
class PlayerCubit extends WatchingCubit<PlayerState> {
  PlayerCubit(this._playback, this._library, this._session)
    : super(_compose(_playback, _library, _session)) {
    watch([
      _playback.changes,
      _library.changes,
      _session.changes,
    ], () => emit(_compose(_playback, _library, _session)));
  }

  final PlaybackRepository _playback;
  final LibraryRepository _library;
  final SessionRepository _session;

  static PlayerState _compose(
    PlaybackRepository playback,
    LibraryRepository library,
    SessionRepository session,
  ) {
    final current = playback.current;
    final source = current.sourcePlaylistId;
    final ownsSource = library.current.own.any((p) => p.id == source);
    return PlayerState(
      playback: current,
      liked: library.current.likedTrackIds.contains(current.track?.id),
      shareablePlaylistId: session.current.signedIn && ownsSource
          ? source
          : null,
    );
  }

  /// See [PlaybackRepository.play].
  Future<bool> play(
    Track track, {
    List<Track>? queue,
    String? sourcePlaylistId,
  }) => _playback.play(track, queue: queue, sourcePlaylistId: sourcePlaylistId);

  /// See [PlaybackRepository.playAll].
  Future<bool> playAll(List<Track> tracks, {String? sourcePlaylistId}) =>
      _playback.playAll(tracks, sourcePlaylistId: sourcePlaylistId);

  /// See [PlaybackRepository.toggle].
  Future<bool> toggle() => _playback.toggle();

  Future<void> next() => _playback.next();
  Future<void> previous() => _playback.previous();
  Future<void> seek(Duration position) => _playback.seek(position);

  Future<void> toggleLike() async {
    if (state.track case final track?) await _library.toggleLike(track.id);
  }
}
