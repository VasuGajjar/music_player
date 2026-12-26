import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../../domain/models/track.dart';
import 'audio_engine.dart';
import 'resuming_audio_reader.dart';

/// Plays songs for real, streamed through a [ResumingAudioReader].
class JustAudioEngine implements AudioEngine {
  JustAudioEngine(this._reader) {
    _errors = _player.errorStream.listen(_fail);
  }

  final ResumingAudioReader _reader;
  final _player = AudioPlayer();
  final _failures = StreamController<Object>.broadcast();
  late final StreamSubscription<void> _errors;

  /// The song being streamed, if the loaded one is.
  _StreamedSong? _current;

  @override
  Stream<Duration> get position => _player
      .createPositionStream(
        minPeriod: const Duration(milliseconds: 200),
        maxPeriod: const Duration(milliseconds: 500),
      )
      // Whole seconds are all anyone shows.
      .map((position) => Duration(seconds: position.inSeconds))
      .distinct();

  @override
  Stream<void> get completed => _player.processingStateStream.where(
    (state) => state == ProcessingState.completed,
  );

  @override
  Stream<bool> get playingChanged => _player.playingStream;

  @override
  Stream<bool> get buffering => _player.processingStateStream
      .map(
        (state) =>
            state == ProcessingState.loading ||
            state == ProcessingState.buffering,
      )
      .distinct();

  @override
  Stream<Object> get failures => _failures.stream;

  @override
  Future<Duration?> load(
    Track track, {
    String? savedAt,
    Duration position = Duration.zero,
  }) {
    if (savedAt != null) {
      _current = null;
      return _player.setAudioSource(
        AudioSource.file(savedAt),
        initialPosition: position,
      );
    }
    late final _StreamedSong source;
    source = _current = _StreamedSong(
      _reader,
      track.id,
      // A song that was left while it was still trying is no longer news.
      onGaveUp: (error) {
        if (identical(source, _current)) _fail(error);
      },
    );
    // The player would keep retrying a song the reader has given up on.
    return Future.any([
      _player.setAudioSource(source, initialPosition: position),
      source.gaveUp,
    ]);
  }

  @override
  Future<void> preload(Track track) async {
    try {
      await _reader.link(track.id);
    } on Exception {
      // It will be tried again, and reported, when it is that song's turn.
    }
  }

  @override
  Future<void> play() async => unawaited(_player.play());

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  void dispose() {
    unawaited(_errors.cancel());
    unawaited(_failures.close());
    unawaited(_player.dispose());
  }

  void _fail(Object error) {
    if (!_failures.isClosed) _failures.add(error);
  }
}

/// Feeds a song to the player from the [ResumingAudioReader].
// StreamAudioSource is marked experimental, but has been stable for years.
// ignore: experimental_member_use
class _StreamedSong extends StreamAudioSource {
  _StreamedSong(this._reader, this._trackId, {required this._onGaveUp}) {
    // Nobody may be waiting for it any more.
    _gaveUp.future.ignore();
  }

  final ResumingAudioReader _reader;
  final String _trackId;
  final void Function(Object error) _onGaveUp;
  final _gaveUp = Completer<Never>();

  /// Fails once the song can't be read any further.
  Future<Never> get gaveUp => _gaveUp.future;

  @override
  // ignore: experimental_member_use
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    try {
      final file = await _reader.link(_trackId);
      final from = start ?? 0;
      final to = end ?? file.contentLength;
      // ignore: experimental_member_use
      return StreamAudioResponse(
        sourceLength: file.contentLength,
        contentLength: to - from,
        offset: from,
        contentType: 'audio/mp4',
        stream: _reader
            .read(_trackId, start: from, end: to)
            .handleError(_giveUp),
      );
    } on Exception catch (error) {
      _giveUp(error);
      rethrow;
    }
  }

  void _giveUp(Object error) {
    if (_gaveUp.isCompleted) return;
    _gaveUp.completeError(error);
    _onGaveUp(error);
  }
}
