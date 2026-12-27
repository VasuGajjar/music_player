import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/domain/models/loop_mode.dart';
import 'package:music_player/domain/models/playback_state.dart';

import '../../helpers/tracks.dart';

void main() {
  final queue = [track('a'), track('b')];

  PlaybackState at(int seconds, {required bool playing}) => PlaybackState(
    track: queue.first,
    playing: playing,
    position: Duration(seconds: seconds),
    queue: queue,
  );

  test('is kept paused, with its song, queue and modes', () {
    final playing = PlaybackState(
      track: queue.last,
      playing: true,
      buffering: true,
      queue: queue,
      sourcePlaylistId: 'mix',
      shuffle: true,
      loop: LoopMode.song,
      inOrder: queue.reversed.toList(),
    );
    expect(
      playing.kept,
      PlaybackState(
        track: queue.last,
        queue: queue,
        sourcePlaylistId: 'mix',
        shuffle: true,
        loop: LoopMode.song,
        inOrder: queue.reversed.toList(),
      ),
    );
  });

  test('keeps the place by the half minute while playing', () {
    expect(at(29, playing: true).kept.position, Duration.zero);
    expect(at(59, playing: true).kept.position, const Duration(seconds: 30));
    expect(at(30, playing: true).kept, at(59, playing: true).kept);
  });

  test('keeps the exact place when paused', () {
    expect(at(59, playing: false).kept.position, const Duration(seconds: 59));
  });

  test('a queue that was never shuffled is in order as it is', () {
    expect(PlaybackState(queue: queue).inOrder, queue);
  });
}
