import 'dart:async';

import 'package:music_player/data/services/audio_engine.dart';
import 'package:music_player/domain/models/track.dart';

/// An engine that does what a test tells it to, and says what it was told.
class FakeAudioEngine implements AudioEngine {
  final positions = StreamController<Duration>.broadcast(sync: true);
  final completions = StreamController<void>.broadcast(sync: true);
  final playingChanges = StreamController<bool>.broadcast(sync: true);
  final bufferingChanges = StreamController<bool>.broadcast(sync: true);
  final failureEvents = StreamController<Object>.broadcast(sync: true);

  /// The ids of every song loaded, and of every song made ready ahead of time.
  final loads = <String>[];
  final preloads = <String>[];

  /// Songs that fail to load.
  final broken = <String>{};

  /// Holds a song's loading back until completed.
  final gates = <String, Completer<void>>{};

  /// Where the last song was loaded from, if from the phone.
  String? savedAt;

  Duration? length;
  bool playing = false;

  @override
  Stream<Duration> get position => positions.stream;

  @override
  Stream<void> get completed => completions.stream;

  @override
  Stream<bool> get playingChanged => playingChanges.stream;

  @override
  Stream<bool> get buffering => bufferingChanges.stream;

  @override
  Stream<Object> get failures => failureEvents.stream;

  @override
  Future<Duration?> load(
    Track track, {
    String? savedAt,
    Duration position = Duration.zero,
  }) async {
    loads.add(track.id);
    this.savedAt = savedAt;
    await gates[track.id]?.future;
    if (broken.contains(track.id)) throw Exception('broken');
    return length;
  }

  @override
  Future<void> preload(Track track) async => preloads.add(track.id);

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(Duration position) async {}

  @override
  void dispose() {
    for (final controller in [
      positions,
      completions,
      playingChanges,
      bufferingChanges,
      failureEvents,
    ]) {
      unawaited(controller.close());
    }
  }
}
