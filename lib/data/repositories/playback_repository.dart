import 'dart:async';

import '../../domain/models/playback_state.dart';
import '../../domain/models/track.dart';
import '../services/audio_engine.dart';
import 'download_repository.dart';
import 'observed.dart';
import 'settings_repository.dart';

/// Owns the queue and decides what may play, on top of an [AudioEngine].
class PlaybackRepository {
  PlaybackRepository(
    this._engine,
    this._downloads,
    this._settings, {
    PlaybackState initial = const PlaybackState(),
  }) : _state = Observed(initial) {
    _subscriptions = [
      _engine.position.listen(
        (position) => _state.value = current.copyWith(position: position),
      ),
      _engine.completed.listen((_) => _onCompleted()),
      _settings.changes.listen((_) => _pauseIfUnavailable()),
      _downloads.changes.listen((_) => _pauseIfUnavailable()),
    ];
    if (initial.track case final track?) {
      unawaited(_engine.load(track, position: initial.position));
    }
  }

  /// Past this point, "previous" restarts the song instead of leaving it.
  static const _restartAfter = Duration(seconds: 3);

  final AudioEngine _engine;
  final DownloadRepository _downloads;
  final SettingsRepository _settings;
  final Observed<PlaybackState> _state;
  late final List<StreamSubscription<void>> _subscriptions;

  PlaybackState get current => _state.value;
  Stream<PlaybackState> get changes => _state.changes;

  /// Plays [track] from the start. Passing a [queue] replaces the current one
  /// and its source playlist.
  ///
  /// Returns false, changing nothing, if the app is offline and the song isn't
  /// saved on this phone.
  Future<bool> play(
    Track track, {
    List<Track>? queue,
    String? sourcePlaylistId,
  }) async {
    if (!_isAvailable(track)) return false;
    final keepQueue = queue == null;
    _state.value = PlaybackState(
      track: track,
      playing: true,
      queue: queue ?? current.queue,
      sourcePlaylistId: keepQueue ? current.sourcePlaylistId : sourcePlaylistId,
    );
    await _engine.load(track);
    // It may have been paused while it loaded.
    if (current.playing) await _engine.play();
    return true;
  }

  /// Queues [tracks] and starts with the first one that can play. Returns false
  /// if none can.
  Future<bool> playAll(List<Track> tracks, {String? sourcePlaylistId}) async {
    for (final track in tracks) {
      if (!_isAvailable(track)) continue;
      return play(track, queue: tracks, sourcePlaylistId: sourcePlaylistId);
    }
    return false;
  }

  /// Plays or pauses. Returns false if the song can't be played offline.
  Future<bool> toggle() async {
    final track = current.track;
    if (track == null) return false;
    if (current.playing) {
      await _pause();
      return true;
    }
    if (!_isAvailable(track)) return false;
    _state.value = current.copyWith(playing: true);
    await _engine.play();
    return true;
  }

  Future<void> next() => _skip(1);

  Future<void> previous() =>
      current.position > _restartAfter ? seek(Duration.zero) : _skip(-1);

  Future<void> seek(Duration position) async {
    _state.value = current.copyWith(position: position);
    await _engine.seek(position);
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _engine.dispose();
    _state.close();
  }

  bool _isAvailable(Track track) =>
      !_settings.current.offline ||
      (_downloads.current[track.id]?.isComplete ?? false);

  /// Moves through the queue in steps of [step], wrapping around, to the first
  /// song that can play. Returns false if there is none.
  Future<bool> _skip(int step) async {
    final queue = current.queue;
    final here = queue.indexWhere((t) => t.id == current.track?.id);
    final start = here == -1 && step < 0 ? 0 : here;
    for (var i = 1; i <= queue.length; i++) {
      final track = queue[(start + step * i) % queue.length];
      if (!_isAvailable(track)) continue;
      _state.value = current.copyWith(track: track, position: Duration.zero);
      await _engine.load(track);
      if (current.playing) await _engine.play();
      return true;
    }
    return false;
  }

  Future<void> _onCompleted() async {
    if (await _skip(1)) return;
    await _pause();
    await seek(Duration.zero);
  }

  /// Stops a streaming song when the app goes offline.
  Future<void> _pauseIfUnavailable() async {
    final track = current.track;
    if (current.playing && track != null && !_isAvailable(track)) {
      await _pause();
    }
  }

  Future<void> _pause() async {
    _state.value = current.copyWith(playing: false);
    await _engine.pause();
  }
}
