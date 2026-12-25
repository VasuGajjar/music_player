import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/audio_stream_resolver.dart';
import 'package:music_player/data/services/newpipe_stream_resolver.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const resolver = NewPipeStreamResolver();

  void answer(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(NewPipeStreamResolver.channel, handler);
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        NewPipeStreamResolver.channel,
        null,
      ),
    );
  }

  test('reads what the Android side sends', () async {
    answer((call) async {
      expect(call.method, 'resolve');
      expect(call.arguments, 'abc');
      return {
        'url': 'https://audio.test/play?expire=1800000000&c=VISIONOS',
        'headers': {'User-Agent': 'x'},
        'itag': 140,
        'contentLength': 4200000,
        'durationMs': 259000,
      };
    });
    final link = await resolver.resolve('abc');

    expect(link.itag, 140);
    expect(link.contentLength, 4200000);
    expect(link.length, const Duration(seconds: 259));
    expect(link.headers, {'User-Agent': 'x'});
    // Twenty minutes before YouTube's own time.
    expect(
      link.expiresAt!.millisecondsSinceEpoch,
      (1800000000 - 20 * 60) * 1000,
    );
  });

  test('tells a song that will never play from one to try again', () async {
    answer((_) => throw PlatformException(code: 'unavailable', message: 'x'));
    await expectLater(
      resolver.resolve('abc'),
      throwsA(isA<SongUnavailableException>()),
    );

    answer((_) => throw PlatformException(code: 'network'));
    await expectLater(
      resolver.resolve('abc'),
      throwsA(isA<PlatformException>()),
    );
  });
}
