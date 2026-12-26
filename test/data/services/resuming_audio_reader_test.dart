import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/data/services/audio_stream_resolver.dart';
import 'package:music_player/data/services/resuming_audio_reader.dart';

/// A 1000-byte song where every byte says where it is, so a gap or a repeat
/// shows up in the result.
final _song = [for (var i = 0; i < 1000; i++) i % 251];

/// Hands out a new numbered link each time.
class _Resolver implements AudioStreamResolver {
  int calls = 0;
  Object? error;

  /// Sizes to report, by call. The song's real size when there are none left.
  List<int> sizes = [];
  Duration life = const Duration(hours: 6);

  @override
  Future<AudioStreamLink> resolve(String trackId) async {
    calls++;
    if (error case final error?) throw error;
    return AudioStreamLink(
      url: Uri.parse('https://audio.test/$trackId/$calls'),
      headers: const {'User-Agent': 'test'},
      itag: 140,
      contentLength: sizes.isEmpty ? _song.length : sizes.removeAt(0),
      length: const Duration(seconds: 60),
      expiresAt: DateTime.now().add(life),
    );
  }
}

/// How the server treats one request.
typedef _Answer = http.StreamedResponse Function(int start, int end);

http.StreamedResponse _serve(int start, int end) => http.StreamedResponse(
  Stream.fromIterable([
    for (var i = start; i < end; i += 100)
      _song.sublist(i, i + 100 > end ? end : i + 100),
  ]),
  206,
);

http.StreamedResponse _refuse(int start, int end) =>
    http.StreamedResponse(const Stream.empty(), 403);

/// Sends [bytes], then does what [after] says.
_Answer _serveOnly(int bytes, Stream<List<int>> Function() after) =>
    (start, end) => http.StreamedResponse(() async* {
      yield _song.sublist(start, start + bytes);
      yield* after();
    }(), 206);

void main() {
  late _Resolver resolver;
  late List<http.BaseRequest> requests;

  /// A reader whose server gives [answers] in turn, then behaves.
  ResumingAudioReader readerFor(List<_Answer> answers) {
    final client = MockClient.streaming((request, _) async {
      requests.add(request);
      final range = RegExp(
        r'^bytes=(\d+)-(\d+)$',
      ).firstMatch(request.headers['Range']!)!;
      final answer = answers.isEmpty ? _serve : answers.removeAt(0);
      return answer(int.parse(range[1]!), int.parse(range[2]!) + 1);
    });
    return ResumingAudioReader(
      resolver,
      client,
      silence: const Duration(milliseconds: 60),
      waits: const [Duration.zero, Duration(milliseconds: 1)],
    );
  }

  Future<List<int>> collect(Stream<List<int>> stream) async => [
    await for (final chunk in stream) ...chunk,
  ];

  setUp(() {
    resolver = _Resolver();
    requests = [];
  });

  test('reads a song from start to end over one request', () async {
    expect(await collect(readerFor([]).read('a')), _song);
    expect(requests, hasLength(1));
    expect(requests.single.headers['User-Agent'], 'test');
  });

  test('reads only the part asked for', () async {
    final reader = readerFor([]);
    expect(
      await collect(reader.read('a', start: 300, end: 450)),
      _song.sublist(300, 450),
    );
  });

  test('gets a fresh link when the first one is refused', () async {
    expect(await collect(readerFor([_refuse]).read('a')), _song);
    expect(requests.map((r) => r.url.path), ['/a/1', '/a/2']);
  });

  test('continues from the same byte when cut off part way', () async {
    final reader = readerFor([
      _serveOnly(400, () => const Stream.empty()),
      _serveOnly(
        300,
        () => Stream.error(const SocketException('Connection reset')),
      ),
    ]);
    expect(await collect(reader.read('a')), _song);
    expect(requests.map((r) => r.headers['Range']), [
      'bytes=0-999',
      'bytes=400-999',
      'bytes=700-999',
    ]);
  });

  test('moves on when the server goes silent', () async {
    final reader = readerFor([
      _serveOnly(500, () => StreamController<List<int>>().stream),
    ]);
    expect(await collect(reader.read('a')), _song);
    expect(requests, hasLength(2));
  });

  test("doesn't mistake a paused player for a silent server", () async {
    final reader = readerFor([]);
    final received = <int>[];
    final done = Completer<void>();
    late final StreamSubscription<List<int>> subscription;
    subscription = reader.read('a').listen((chunk) {
      received.addAll(chunk);
      if (received.length == 300) {
        subscription.pause(
          Future<void>.delayed(const Duration(milliseconds: 200)),
        );
      }
    }, onDone: done.complete);
    await done.future;
    expect(received, _song);
    expect(requests, hasLength(1));
  });

  test('gives up after five attempts in a row without a byte', () async {
    final reader = readerFor(List.filled(20, _refuse, growable: true));
    await expectLater(
      collect(reader.read('a')),
      throwsA(isA<StreamRefusedException>()),
    );
    expect(requests, hasLength(5));
  });

  test('keeps going for as long as each link brings something', () async {
    final reader = readerFor([
      for (var i = 0; i < 9; i++) _serveOnly(100, () => const Stream.empty()),
    ]);
    expect(await collect(reader.read('a')), _song);
    expect(requests, hasLength(10));
  });

  test('never glues two different files together', () async {
    resolver.sizes = [1000, 900, 1000];
    final reader = readerFor([_serveOnly(400, () => const Stream.empty())]);
    expect(await collect(reader.read('a')), _song);
    // The 900-byte file was skipped, not read.
    expect(requests.map((r) => r.url.path), ['/a/1', '/a/3']);
  });

  test('gives up at once on a song that can never play', () async {
    resolver.error = const SongUnavailableException('private');
    await expectLater(
      collect(readerFor([]).read('a')),
      throwsA(isA<SongUnavailableException>()),
    );
    expect(resolver.calls, 1);
  });

  test('tries again when finding the link fails', () async {
    resolver.error = const SocketException('offline');
    final reading = collect(readerFor([]).read('a'));
    await Future<void>.delayed(Duration.zero);
    resolver.error = null;
    expect(await reading, _song);
  });

  test('looking up a link ahead of time also tries again', () async {
    resolver.error = const SocketException('offline');
    final link = readerFor([]).link('a');
    await Future<void>.delayed(Duration.zero);
    resolver.error = null;
    expect((await link).contentLength, 1000);
  });

  test('looking up a link gives up in the end', () async {
    resolver.error = const SocketException('offline');
    await expectLater(readerFor([]).link('a'), throwsA(isA<SocketException>()));
    expect(resolver.calls, 5);
  });

  test('reuses a link that is still good, and replaces an old one', () async {
    final reader = readerFor([]);
    await reader.link('a');
    await collect(reader.read('a'));
    expect(resolver.calls, 1);

    resolver.life = Duration.zero;
    await reader.link('b');
    await collect(reader.read('b'));
    expect(resolver.calls, 3);
  });
}
