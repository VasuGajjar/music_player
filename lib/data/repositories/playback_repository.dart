import 'dart:async';
import 'dart:math';

import '../../domain/models/loop_mode.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/track.dart';
import '../services/audio_engine.dart';
import 'download_repository.dart';
import 'history_repository.dart';
import 'observed.dart';
import 'settings_repository.dart';

/// Owns the queue and decides what may play, on top of an [AudioEngine].
class PlaybackRepository {
  PlaybackRepository(
    this._engine,
    this._downloads,
    this._settings,
    this._history, {
    PlaybackState initial = const PlaybackState(),
    Random? random,
  }) : _state = Observed(initial),
       _random = random ?? Random() {
    _subscriptions = [
      _engine.position.listen(_onPosition),
      _engine.completed.listen((_) => _onCompleted()),
      _engine.playingChanged.listen(_onPlayingChanged),
      _engine.buffering.listen(_onBuffering),
      _engine.failures.listen((_) => _onBroken()),
      _settings.changes.listen((_) => _pauseIfUnavailable()),
      _downloads.changes.listen((_) => _pauseIfUnavailable()),
    ];
  }

  /// Past this point, "previous" restarts the song instead of leaving it.
  static const _restartAfter = Duration(seconds: 3);

  /// Songs in a row that may fail before playback stops trying.
  static const _maxFailures = 3;

  final AudioEngine _engine;
  final DownloadRepository _downloads;
  final SettingsRepository _settings;
  final HistoryRepository _history;
  final Observed<PlaybackState> _state;
  final Random _random;
  final _failures = StreamController<PlaybackFailure>.broadcast();
  late final List<StreamSubscription<void>> _subscriptions;

  /// Numbers each load, so a slow song can't replace one picked after it.
  int _latestLoad = 0;

  /// The id of the song the engine has, or null while it has none.
  String? _loaded;
  int _failuresInARow = 0;

  PlaybackState get current => _state.value;
  Stream<PlaybackState> get changes => _state.changes;

  /// Songs that wouldn't play. They are skipped, up to a few in a row.
  Stream<PlaybackFailure> get failures => _failures.stream;

  /// Whether there is a song that [toggle] could play. While the app is offline,
  /// it has to be saved on this phone.
  bool get canPlay => switch (current.track) {
    null => false,
    final track => _isAvailable(track),
  };

  /// Plays [track] from the start. Passing a [queue] replaces the current one
  /// and its source playlist. With shuffle on, the rest of it is mixed.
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
      queue: switch (queue) {
        null => current.queue,
        _ when current.shuffle => _shuffled(queue, first: track),
        _ => queue,
      },
      sourcePlaylistId: keepQueue ? current.sourcePlaylistId : sourcePlaylistId,
      shuffle: current.shuffle,
      loop: current.loop,
      inOrder: queue ?? current.inOrder,
    );
    _failuresInARow = 0;
    await _load(track);
    return true;
  }

  /// Queues [tracks] and starts with the first one that can play, or with any of
  /// those if shuffle is on. Returns false if none can.
  Future<bool> playAll(List<Track> tracks, {String? sourcePlaylistId}) async {
    final candidates = current.shuffle
        ? ([...tracks]..shuffle(_random))
        : tracks;
    for (final track in candidates) {
      if (!_isAvailable(track)) continue;
      return play(track, queue: tracks, sourcePlaylistId: sourcePlaylistId);
    }
    return false;
  }

  /// Adds [track] to the end of the queue. Into an empty player it goes as the
  /// current song, paused.
  ///
  /// Returns false, changing nothing, if the queue already has it.
  bool addToQueue(Track track) {
    if (current.track == null) {
      _state.value = current.copyWith(
        track: track,
        queue: [track],
        inOrder: [track],
      );
      return true;
    }
    final isQueued = [
      current.track!,
      ...current.queue,
    ].any((t) => t.id == track.id);
    if (isQueued) return false;
    _rearrange(
      current.copyWith(
        queue: [...current.queue, track],
        inOrder: [...current.inOrder, track],
      ),
    );
    return true;
  }

  /// Takes [track] out of the queue, unless it is the current song.
  void removeFromQueue(Track track) {
    if (track.id == current.track?.id) return;
    List<Track> without(List<Track> queue) => [
      for (final t in queue)
        if (t.id != track.id) t,
    ];
    _rearrange(
      current.copyWith(
        queue: without(current.queue),
        inOrder: without(current.inOrder),
      ),
    );
  }

  /// Mixes the queue behind the current song, or puts it back in its own order.
  /// Later queues follow suit.
  void setShuffle(bool shuffle) {
    if (shuffle == current.shuffle) return;
    final inOrder = shuffle ? current.queue : current.inOrder;
    _rearrange(
      current.copyWith(
        shuffle: shuffle,
        queue: shuffle ? _shuffled(inOrder, first: current.track) : inOrder,
        inOrder: inOrder,
      ),
    );
  }

  void setLoop(LoopMode loop) => _rearrange(current.copyWith(loop: loop));

  /// Moves a song within [PlaybackState.upNext], to where it should end up.
  void moveUpNext(int from, int to) {
    final upNext = current.upNext;
    upNext.insert(to, upNext.removeAt(from));
    final queue = current.queue;
    final here = queue.indexWhere((t) => t.id == current.track?.id);
    if (here == -1) return _requeue(upNext);
    // Keep the current song where it was, so that the queue still starts over
    // at the same point.
    final untilEnd = queue.length - 1 - here;
    final before = current.loop == LoopMode.off
        ? queue.take(here)
        : upNext.skip(untilEnd);
    _requeue([...before, queue[here], ...upNext.take(untilEnd)]);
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
    if (_loaded == track.id) {
      await _playLoaded(track);
    } else {
      _failuresInARow = 0;
      await _load(track, position: current.position);
    }
    return true;
  }

  /// Goes to the next song, or from the last one back to the first.
  Future<void> next() => _skipTo(_neighbour(1));

  Future<void> previous() => current.position > _restartAfter
      ? seek(Duration.zero)
      : _skipTo(_neighbour(-1));

  Future<void> seek(Duration position) async {
    _state.value = current.copyWith(position: position);
    // A song that isn't loaded yet will start from here.
    if (_loaded == current.track?.id) await _engine.seek(position);
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _engine.dispose();
    _state.close();
    unawaited(_failures.close());
  }

  bool _isAvailable(Track track) =>
      !_settings.current.offline ||
      (_downloads.current[track.id]?.isComplete ?? false);

  /// Loads [track], then plays it unless it was paused in the meantime.
  Future<void> _load(Track track, {Duration position = Duration.zero}) async {
    final load = ++_latestLoad;
    _loaded = null;
    _state.value = current.copyWith(buffering: true);
    try {
      final length = await _engine.load(
        track,
        savedAt: _downloads.pathOf(track.id),
        position: position,
      );
      if (load != _latestLoad) return;
      _loaded = track.id;
      final moved = current.position != position;
      _state.value = current.copyWith(buffering: false, length: length);
      if (moved) await _engine.seek(current.position);
      if (current.playing) await _playLoaded(track);
      _preloadNext();
    } on Exception {
      if (load == _latestLoad) await _onFailed(track);
    }
  }

  void _requeue(List<Track> queue) =>
      _rearrange(current.copyWith(queue: queue));

  /// Switches to [arranged], and gets the next song ready if that is another.
  void _rearrange(PlaybackState arranged) {
    final next = _following;
    _state.value = arranged;
    if (_loaded != null && _following != next) _preloadNext();
  }

  List<Track> _shuffled(List<Track> queue, {required Track? first}) => [
    for (final t in queue)
      if (t.id == first?.id) t,
    ...[
      for (final t in queue)
        if (t.id != first?.id) t,
    ]..shuffle(_random),
  ];

  void _preloadNext() {
    final next = _following;
    if (next == null || next.id == current.track?.id) return;
    if (_downloads.pathOf(next.id) == null) unawaited(_engine.preload(next));
  }

  Future<void> _playLoaded(Track track) {
    _history.add(track);
    return _engine.play();
  }

  /// The song that comes after this one by itself. Null if playback stops here.
  Track? get _following =>
      _neighbour(1, startOver: current.loop != LoopMode.off);

  /// The nearest song in the queue that can play, in steps of [step]. With
  /// [startOver] that wraps around, to the current one at last. Null if there is
  /// none.
  Track? _neighbour(int step, {bool startOver = true}) {
    final queue = current.queue;
    final here = queue.indexWhere((t) => t.id == current.track?.id);
    final start = here == -1 && step < 0 ? 0 : here;
    final steps = startOver ? queue.length : queue.length - 1 - here;
    for (var i = 1; i <= steps; i++) {
      final track = queue[(start + step * i) % queue.length];
      if (_isAvailable(track)) return track;
    }
    return null;
  }

  /// Moves to [track]. Returns false if there is none.
  Future<bool> _skipTo(Track? track) async {
    if (track == null) return false;
    _state.value = current.copyWith(track: track, position: Duration.zero);
    await _load(track);
    return true;
  }

  void _onPosition(Duration position) {
    // Until the next song has loaded, the engine still talks about the last.
    if (_loaded == null) return;
    if (position > Duration.zero) _failuresInARow = 0;
    _state.value = current.copyWith(position: position);
  }

  void _onPlayingChanged(bool playing) {
    if (_loaded == null) return;
    _state.value = current.copyWith(playing: playing);
  }

  void _onBuffering(bool buffering) {
    if (_loaded == null) return;
    _state.value = current.copyWith(buffering: buffering);
  }

  Future<void> _onCompleted() async {
    if (_loaded == null) return;
    if (current.loop == LoopMode.song) return _repeat();
    if (await _skipTo(_following)) return;
    await _pause();
    await seek(Duration.zero);
  }

  /// Starts the current song again, unless another is picked meanwhile.
  Future<void> _repeat() async {
    final track = current.track!;
    await seek(Duration.zero);
    if (_loaded == track.id && current.playing) await _playLoaded(track);
  }

  /// The loaded song broke while it played.
  Future<void> _onBroken() async {
    final track = current.track;
    if (_loaded == null || track == null) return;
    await _onFailed(track);
  }

  /// Moves on to the next song, or stops if that keeps happening.
  Future<void> _onFailed(Track track) async {
    _loaded = null;
    _failuresInARow++;
    final gaveUp =
        !current.playing ||
        _failuresInARow >= _maxFailures ||
        _following == null;
    _failures.add(PlaybackFailure(track, gaveUp: gaveUp));
    if (gaveUp) {
      _state.value = current.copyWith(buffering: false);
      await _pause();
    } else {
      await _skipTo(_following);
    }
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
