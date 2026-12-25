import 'dart:async';

import '../../domain/models/track.dart';
import 'audio_engine.dart';

/// Moves the clock forward without making a sound.
class SimulatedAudioEngine implements AudioEngine {
  static const _tick = Duration(seconds: 1);

  final _position = StreamController<Duration>.broadcast();
  final _completed = StreamController<void>.broadcast();

  Timer? _timer;
  Duration _elapsed = Duration.zero;
  Duration _length = Duration.zero;

  @override
  Stream<Duration> get position => _position.stream;

  @override
  Stream<void> get completed => _completed.stream;

  @override
  Stream<bool> get playingChanged => const Stream.empty();

  @override
  Stream<bool> get buffering => const Stream.empty();

  @override
  Stream<Object> get failures => const Stream.empty();

  @override
  Future<Duration?> load(
    Track track, {
    String? savedAt,
    Duration position = Duration.zero,
  }) async {
    _timer?.cancel();
    _length = track.length ?? Duration.zero;
    _elapsed = position;
    return track.length;
  }

  @override
  Future<void> preload(Track track) async {}

  @override
  Future<void> play() async {
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (_) => _advance());
  }

  @override
  Future<void> pause() async => _timer?.cancel();

  @override
  Future<void> seek(Duration position) async => _elapsed = position;

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_position.close());
    unawaited(_completed.close());
  }

  void _advance() {
    _elapsed += _tick;
    if (_elapsed < _length) {
      _position.add(_elapsed);
    } else {
      _timer?.cancel();
      _completed.add(null);
    }
  }
}
