import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/repositories/playback_repository.dart';
import 'package:music_player/data/repositories/simulated_download_repository.dart';
import 'package:music_player/data/services/audio_engine.dart';
import 'package:music_player/data/services/simulated_audio_engine.dart';
import 'package:music_player/domain/models/download.dart';
import 'package:music_player/domain/models/playback_state.dart';
import 'package:music_player/domain/models/track.dart';

import '../../helpers/tracks.dart';

final a = track('a', seconds: 10);
final b = track('b', seconds: 10);
final c = track('c', seconds: 10);

void main() {
  late InMemorySettingsRepository settings;
  late SimulatedDownloadRepository downloads;
  late PlaybackRepository player;

  void clockTest(
    String name,
    Future<void> Function(WidgetTester) body, {
    List<Download> saved = const [],
    PlaybackState initial = const PlaybackState(),
  }) {
    testWidgets(name, (tester) async {
      settings = InMemorySettingsRepository();
      downloads = SimulatedDownloadRepository(settings, seed: saved);
      player = PlaybackRepository(
        SimulatedAudioEngine(),
        downloads,
        settings,
        initial: initial,
      );
      await body(tester);
      player.dispose();
      downloads.dispose();
      settings.dispose();
    });
  }

  String? now() => player.current.track?.id;

  clockTest('playing a song starts it from the beginning', (tester) async {
    expect(await player.play(b, queue: [a, b, c]), isTrue);
    await tester.pump(const Duration(seconds: 3));

    expect(now(), 'b');
    expect(player.current.playing, isTrue);
    expect(player.current.position, const Duration(seconds: 3));
  });

  clockTest('next wraps to the start of the queue', (tester) async {
    await player.play(c, queue: [a, b, c]);
    await player.next();

    expect(now(), 'a');
  });

  clockTest('previous goes back within the first three seconds', (
    tester,
  ) async {
    await player.play(b, queue: [a, b, c]);
    await tester.pump(const Duration(seconds: 3));
    await player.previous();

    expect(now(), 'a');
  });

  clockTest('previous restarts the song after three seconds', (tester) async {
    await player.play(b, queue: [a, b, c]);
    await tester.pump(const Duration(seconds: 4));
    await player.previous();

    expect(now(), 'b');
    expect(player.current.position, Duration.zero);
  });

  clockTest('the end of a song starts the next one', (tester) async {
    await player.play(a, queue: [a, b]);
    await tester.pump(const Duration(seconds: 11));

    expect(now(), 'b');
    expect(player.current.playing, isTrue);
  });

  clockTest('skipping while paused stays paused', (tester) async {
    await player.play(a, queue: [a, b]);
    await player.toggle();
    await player.next();
    await tester.pump(const Duration(seconds: 2));

    expect(now(), 'b');
    expect(player.current.playing, isFalse);
    expect(player.current.position, Duration.zero);
  });

  clockTest('playing without a queue keeps the current queue and source', (
    tester,
  ) async {
    await player.play(a, queue: [a, b, c], sourcePlaylistId: 'mix');
    await player.play(c);

    expect(player.current.queue, [a, b, c]);
    expect(player.current.sourcePlaylistId, 'mix');
  });

  clockTest('a new queue replaces the source playlist', (tester) async {
    await player.play(a, queue: [a], sourcePlaylistId: 'mix');
    await player.play(b, queue: [b]);

    expect(player.current.sourcePlaylistId, isNull);
  });

  clockTest('seeking moves the position', (tester) async {
    await player.play(a, queue: [a]);
    await player.seek(const Duration(seconds: 7));

    expect(player.current.position, const Duration(seconds: 7));
  });

  clockTest(
    'a restored song resumes where it left off',
    (tester) async {
      expect(await player.toggle(), isTrue);
      await tester.pump(const Duration(seconds: 1));

      expect(player.current.position, const Duration(seconds: 6));
    },
    initial: PlaybackState(
      track: a,
      position: const Duration(seconds: 5),
      queue: [a, b],
    ),
  );

  clockTest('playing a list starts with its first song', (tester) async {
    expect(await player.playAll([a, b], sourcePlaylistId: 'mix'), isTrue);

    expect(now(), 'a');
    expect(player.current.queue, [a, b]);
    expect(player.current.sourcePlaylistId, 'mix');
  });

  clockTest('playing an empty list does nothing', (tester) async {
    expect(await player.playAll([]), isFalse);
    expect(now(), isNull);
  });

  group('offline', () {
    clockTest(
      'playing a list starts with its first saved song',
      (tester) async {
        await settings.setOffline(true);

        expect(await player.playAll([a, b, c]), isTrue);
        expect(now(), 'b');
      },
      saved: [Download(track: b, percent: 100)],
    );

    clockTest('refuses a song that is not saved', (tester) async {
      await settings.setOffline(true);

      expect(await player.play(a, queue: [a]), isFalse);
      expect(now(), isNull);
    });

    clockTest(
      'skips songs that are not saved',
      (tester) async {
        await settings.setOffline(true);
        await player.play(a, queue: [a, b, c]);
        await player.next();

        expect(now(), 'c');
      },
      saved: [
        Download(track: a, percent: 100),
        Download(track: c, percent: 100),
      ],
    );

    clockTest('switching to offline pauses a song that is not saved', (
      tester,
    ) async {
      await player.play(a, queue: [a]);
      await settings.setOffline(true);
      await tester.pump(const Duration(seconds: 2));

      expect(player.current.playing, isFalse);
      expect(await player.toggle(), isFalse);
    });

    clockTest(
      'switching to offline keeps playing a saved song',
      (tester) async {
        await player.play(a, queue: [a]);
        await settings.setOffline(true);
        await tester.pump(const Duration(seconds: 2));

        expect(player.current.playing, isTrue);
      },
      saved: [Download(track: a, percent: 100)],
    );

    clockTest('next does nothing when no queued song is saved', (tester) async {
      await player.play(a, queue: [a, b]);
      await settings.setOffline(true);
      await tester.pump();
      await player.next();

      expect(now(), 'a');
      expect(player.current.playing, isFalse);
    });
  });

  testWidgets('pausing while a song is still loading keeps it paused', (
    tester,
  ) async {
    final engine = _SlowEngine();
    final settings = InMemorySettingsRepository();
    final downloads = SimulatedDownloadRepository(settings);
    final playback = PlaybackRepository(engine, downloads, settings);
    addTearDown(playback.dispose);
    addTearDown(downloads.dispose);

    unawaited(playback.play(a));
    await playback.toggle();
    engine.loaded.complete();
    await tester.pump();

    expect(playback.current.playing, isFalse);
    expect(engine.playing, isFalse);
  });
}

/// Takes as long to load as a song over a bad connection.
class _SlowEngine implements AudioEngine {
  final loaded = Completer<void>();
  bool playing = false;

  @override
  Stream<Duration> get position => const Stream.empty();

  @override
  Stream<void> get completed => const Stream.empty();

  @override
  Future<void> load(Track track, {Duration position = Duration.zero}) =>
      loaded.future;

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(Duration position) async {}

  @override
  void dispose() {}
}
