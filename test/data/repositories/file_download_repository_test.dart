import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/data/repositories/file_download_repository.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/services/audio_stream_resolver.dart';
import 'package:music_player/data/services/network_monitor.dart';
import 'package:music_player/data/services/resuming_audio_reader.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/download.dart';
import 'package:music_player/domain/models/settings.dart';
import 'package:music_player/domain/models/track.dart';

import '../../helpers/tracks.dart';

const _size = 1000;
final _audio = [for (var i = 0; i < _size; i++) i % 251];

class _Network implements NetworkMonitor {
  final _changes = StreamController<Network>.broadcast(sync: true);

  @override
  Network current = Network.unmetered;

  @override
  Stream<Network> get changes => _changes.stream;

  void become(Network network) => _changes.add(current = network);
}

class _Resolver implements AudioStreamResolver {
  final unavailable = <String>{};

  @override
  Future<AudioStreamLink> resolve(String trackId) async {
    if (unavailable.contains(trackId)) {
      throw const SongUnavailableException('gone');
    }
    return AudioStreamLink(
      url: Uri.parse('https://audio.test/$trackId'),
      headers: const {},
      itag: 140,
      contentLength: _size,
    );
  }
}

void main() {
  late Directory folder;
  late InMemorySettingsRepository settings;
  late _Network network;
  late _Resolver resolver;
  late List<String> requests;

  /// Holds a song back after its first half, until completed.
  late Map<String, Completer<void>> gates;
  late FileDownloadRepository downloads;

  FileDownloadRepository open({List<Download> initial = const []}) {
    final web = MockClient.streaming((request, _) async {
      final id = request.url.pathSegments.last;
      if (request.url.host == 'art.test') {
        return http.StreamedResponse(Stream.value([1, 2, 3]), 200);
      }
      final range = request.headers['Range']!;
      requests.add('$id $range');
      final start = int.parse(range.substring(6, range.indexOf('-')));
      return http.StreamedResponse(() async* {
        const half = _size ~/ 2;
        if (start < half) yield _audio.sublist(start, half);
        await gates[id]?.future;
        yield _audio.sublist(start < half ? half : start);
      }(), 206);
    });
    return FileDownloadRepository(
      folder: folder,
      reader: ResumingAudioReader(
        resolver,
        web,
        silence: const Duration(seconds: 2),
        waits: const [Duration.zero],
      ),
      web: web,
      settings: settings,
      network: network,
      initial: initial,
    );
  }

  /// Waits until [condition] holds, or fails after two seconds.
  Future<void> until(bool Function() condition) async {
    for (var i = 0; !condition(); i++) {
      if (i > 200) fail('Still waiting. Now: ${downloads.current.values}');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  bool isDone(String id) => downloads.current[id]?.isComplete ?? false;
  List<String> files() => [
    if (folder.existsSync())
      for (final f in folder.listSync()) f.uri.pathSegments.last,
  ]..sort();

  setUp(() {
    folder = Directory(
      '${Directory.systemTemp.createTempSync('downloads').path}/songs',
    );
    settings = InMemorySettingsRepository();
    network = _Network();
    resolver = _Resolver();
    requests = [];
    gates = {};
    downloads = open();
  });

  tearDown(() {
    for (final gate in gates.values) {
      if (!gate.isCompleted) gate.complete();
    }
    downloads.dispose();
    settings.dispose();
    folder.parent.deleteSync(recursive: true);
  });

  test('keeps the audio and the picture', () async {
    const song = Track(
      id: 'a',
      title: 'A',
      artist: 'B',
      cover: CoverStyle.bus,
      artworkUrl: 'https://art.test/a',
    );
    expect(downloads.pathOf('a'), isNull);
    await downloads.save([song]);
    await until(() => isDone('a'));

    expect(File(downloads.pathOf('a')!).readAsBytesSync(), _audio);
    final saved = downloads.current['a']!;
    expect(saved.megabytes, 1);
    final picture = File.fromUri(Uri.parse(saved.track.artworkUrl!));
    expect(picture.readAsBytesSync(), [1, 2, 3]);
    expect(files(), ['a.jpg', 'a.m4a']);
  });

  test('shows how far along a song is', () async {
    gates['a'] = Completer();
    await downloads.save([track('a')]);
    await until(() => downloads.current['a']!.percent == 50);
    expect(downloads.pathOf('a'), isNull);
    gates['a']!.complete();
    await until(() => isDone('a'));
  });

  test('fetches two songs at a time', () async {
    for (final id in ['a', 'b', 'c']) {
      gates[id] = Completer();
    }
    await downloads.save([track('a'), track('b'), track('c')]);
    await until(() => requests.length == 2);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(requests, hasLength(2));

    gates['a']!.complete();
    await until(() => requests.length == 3);
    gates['b']!.complete();
    gates['c']!.complete();
    await until(() => isDone('b') && isDone('c'));
  });

  test('continues where an earlier run of the app stopped', () async {
    downloads.dispose();
    folder.createSync(recursive: true);
    File(
      '${folder.path}/a.$_size.part',
    ).writeAsBytesSync(_audio.sublist(0, 700));
    downloads = open(initial: [Download(track: track('a'), percent: 0)]);
    await until(() => isDone('a'));

    expect(requests, ['a bytes=700-999']);
    expect(File(downloads.pathOf('a')!).readAsBytesSync(), _audio);
    expect(files(), ['a.m4a']);
  });

  test('never continues a different file', () async {
    folder.createSync(recursive: true);
    File('${folder.path}/a.900.part').writeAsBytesSync(List.filled(700, 9));
    await downloads.save([track('a')]);
    await until(() => isDone('a'));

    expect(File(downloads.pathOf('a')!).readAsBytesSync(), _audio);
  });

  test('waits for Wi-Fi if told to', () async {
    network.become(Network.metered);
    await downloads.save([track('a')]);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(requests, isEmpty);
    expect(downloads.isConnected, isFalse);

    network.become(Network.unmetered);
    await until(() => isDone('a'));
  });

  test('uses mobile data if allowed', () async {
    settings.dispose();
    downloads.dispose();
    settings = InMemorySettingsRepository(const Settings(wifiOnly: false));
    network.current = Network.metered;
    downloads = open();
    await downloads.save([track('a')]);
    await until(() => isDone('a'));
  });

  test('stops in offline mode, and goes on after', () async {
    gates['a'] = Completer();
    await downloads.save([track('a')]);
    await until(() => downloads.current['a']!.percent == 50);
    await settings.setOffline(true);
    gates['a']!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(isDone('a'), isFalse);
    expect(downloads.current['a']!.hasFailed, isFalse);

    await settings.setOffline(false);
    await until(() => isDone('a'));
    expect(File(downloads.pathOf('a')!).readAsBytesSync(), _audio);
  });

  test('says when a song cannot be saved, and tries again if asked', () async {
    resolver.unavailable.add('a');
    await downloads.save([track('a'), track('b')]);
    await until(() => downloads.current['a']!.hasFailed && isDone('b'));

    // Nothing else sets it going again.
    network.become(Network.unmetered);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(downloads.current['a']!.hasFailed, isTrue);

    resolver.unavailable.clear();
    await downloads.save([track('a')]);
    await until(() => isDone('a'));
  });

  test('saving again leaves finished songs alone', () async {
    await downloads.save([track('a')]);
    await until(() => isDone('a'));
    await downloads.save([track('a')]);
    expect(isDone('a'), isTrue);
    expect(requests, hasLength(1));
  });

  test('removing deletes everything about that song only', () async {
    await downloads.save([track('a'), track('ab')]);
    await until(() => isDone('a') && isDone('ab'));
    await downloads.remove('a');

    expect(downloads.current.keys, ['ab']);
    expect(files(), ['ab.m4a']);
  });

  test('removing a song on its way cancels it', () async {
    gates['a'] = Completer();
    await downloads.save([track('a')]);
    await until(() => downloads.current['a']!.percent == 50);
    final removing = downloads.remove('a');
    expect(downloads.current, isEmpty);
    gates['a']!.complete();
    await removing;

    expect(files(), isEmpty);
    expect(downloads.current, isEmpty);
  });
}
