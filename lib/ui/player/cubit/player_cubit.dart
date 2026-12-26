import 'package:equatable/equatable.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../data/repositories/playback_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/artist.dart';
import '../../../domain/models/loop_mode.dart';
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

  bool get shuffle => playback.shuffle;
  LoopMode get loop => playback.loop;

  /// See [PlaybackState.upNext].
  List<Track> get upNext => playback.upNext;

  @override
  List<Object?> get props => [playback, liked, shareablePlaylistId];
}

/// The song in the player, wherever in the app it is shown.
class PlayerCubit extends WatchingCubit<PlayerState> {
  PlayerCubit(this._playback, this._library, this._session, this._catalog)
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
  final CatalogRepository _catalog;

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
      shareablePlaylistId: session.current.canShare && ownsSource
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

  /// See [PlaybackRepository.addToQueue].
  bool addToQueue(Track track) => _playback.addToQueue(track);

  /// See [PlaybackRepository.removeFromQueue].
  void removeFromQueue(Track track) => _playback.removeFromQueue(track);

  /// See [PlaybackRepository.moveUpNext].
  void moveUpNext(int from, int to) => _playback.moveUpNext(from, to);

  /// See [PlaybackRepository.toggle].
  Future<bool> toggle() => _playback.toggle();

  /// See [PlaybackRepository.setShuffle].
  void toggleShuffle() => _playback.setShuffle(!state.shuffle);

  void changeLoop() => _playback.setLoop(state.loop.next);

  Future<void> next() => _playback.next();
  Future<void> previous() => _playback.previous();
  Future<void> seek(Duration position) => _playback.seek(position);

  /// Who made [track], or null if that can't be found out right now. See
  /// [CatalogRepository.artistsOf].
  Future<List<Artist>?> artistsOf(Track track) async {
    try {
      return await _catalog.artistsOf(track);
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      return null;
    }
  }

  Future<void> toggleLike() async {
    if (state.track case final track?) await _library.toggleLike(track.id);
  }
}
