import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:music_player/data/services/just_audio_engine.dart';
import 'package:music_player/data/services/newpipe_stream_resolver.dart';
import 'package:music_player/data/services/resuming_audio_reader.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/track.dart';

/// Big Buck Bunny, by the Blender Foundation: Creative Commons, and likely to
/// stay where it is. 10:35 long.
const _song = Track(
  id: 'aqz-KE-bpKQ',
  title: 'Big Buck Bunny',
  artist: 'Blender Foundation',
  cover: CoverStyle.radio,
);

/// Plays from YouTube, on a device, over its own connection:
///
///     flutter test integration_test/playback_test.dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late JustAudioEngine engine;
  late Duration now;

  setUp(() {
    engine = JustAudioEngine(
      ResumingAudioReader(const NewPipeStreamResolver(), http.Client()),
    );
    now = Duration.zero;
    engine.position.listen((position) => now = position);
    engine.failures.listen((error) => debugPrint('PLAYBACK FAILED: $error'));
  });

  tearDown(() => engine.dispose());

  /// Waits for the song to get to [seconds], and says how long that took.
  Future<Duration> reach(int seconds, {required Duration within}) async {
    final watch = Stopwatch()..start();
    while (now.inSeconds < seconds) {
      if (watch.elapsed > within) {
        fail('Got to $now in $within, not to ${seconds}s');
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return watch.elapsed;
  }

  test('starts, and seeks far ahead', () async {
    final watch = Stopwatch()..start();
    final length = await engine.load(_song);
    debugPrint('LOADED in ${watch.elapsedMilliseconds} ms');
    expect(length!.inSeconds, closeTo(635, 2));

    await engine.play();
    await reach(3, within: const Duration(seconds: 15));

    await engine.seek(const Duration(minutes: 8));
    final wait = await reach(483, within: const Duration(seconds: 25));
    debugPrint('SEEK: 3s of sound took ${wait.inMilliseconds} ms');
  });

  // How the player loops one song.
  test('plays again from the start after it ended', () async {
    final length = await engine.load(_song);
    final ended = engine.completed.first;
    await engine.seek(length! - const Duration(seconds: 4));
    await engine.play();
    await ended.timeout(const Duration(seconds: 25));

    await engine.seek(Duration.zero);
    now = Duration.zero;
    await engine.play();
    final wait = await reach(3, within: const Duration(seconds: 15));
    expect(now.inSeconds, lessThan(60));
    debugPrint('AGAIN: 3s of sound took ${wait.inMilliseconds} ms');
  });

  // YouTube cuts many links off after the first megabyte, 65 seconds in.
  test('plays on past the first minute', () async {
    await engine.load(_song);
    await engine.play();
    final wait = await reach(80, within: const Duration(seconds: 100));
    debugPrint('80s of sound took ${wait.inSeconds}s');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
