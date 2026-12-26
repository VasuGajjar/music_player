import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_history_repository.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/repositories/playback_repository.dart';
import 'package:music_player/data/repositories/simulated_download_repository.dart';
import 'package:music_player/data/services/simulated_audio_engine.dart';
import 'package:music_player/domain/models/download.dart';
import 'package:music_player/domain/models/playback_state.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/tracks.dart';

final a = track('a', seconds: 10);
final b = track('b', seconds: 10);
final c = track('c', seconds: 10);
final d = track('d', seconds: 10);

void main() {
  late InMemorySettingsRepository settings;
  late SimulatedDownloadRepository downloads;
  late InMemoryHistoryRepository history;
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
      history = InMemoryHistoryRepository();
      player = PlaybackRepository(
        SimulatedAudioEngine(),
        downloads,
        settings,
        history,
        initial: initial,
      );
      await body(tester);
      player.dispose();
      downloads.dispose();
      history.dispose();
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

  List<String> upNext() => [for (final t in player.current.upNext) t.id];

  clockTest('up next starts after the current song and wraps around', (
    tester,
  ) async {
    await player.play(b, queue: [a, b, c]);

    expect(upNext(), ['c', 'a']);
  });

  group('adding to the queue', () {
    clockTest('puts the song after the rest, before it starts over', (
      tester,
    ) async {
      await player.play(b, queue: [a, b, c], sourcePlaylistId: 'mix');

      expect(player.addToQueue(d), isTrue);
      expect(upNext(), ['c', 'd', 'a']);
      expect(now(), 'b');
      expect(player.current.playing, isTrue);
      expect(player.current.sourcePlaylistId, 'mix');
    });

    clockTest('leaves a song alone that is already in it', (tester) async {
      await player.play(b, queue: [a, b, c]);

      expect(player.addToQueue(c), isFalse);
      expect(player.addToQueue(b), isFalse);
      expect(upNext(), ['c', 'a']);
    });

    clockTest('with an empty player, has the song ready but silent', (
      tester,
    ) async {
      expect(player.addToQueue(a), isTrue);
      expect(now(), 'a');
      expect(player.current.playing, isFalse);

      player.addToQueue(b);
      expect(upNext(), ['b']);
      expect(await player.toggle(), isTrue);
      expect(player.current.playing, isTrue);
    });
  });

  group('moving a song in the queue', () {
    clockTest('changes what plays next', (tester) async {
      await player.play(a, queue: [a, b, c, d]);
      player.moveUpNext(2, 0);
      expect(upNext(), ['d', 'b', 'c']);
      expect(now(), 'a');

      await player.next();
      expect(now(), 'd');
      expect(upNext(), ['b', 'c', 'a']);
    });

    clockTest('keeps songs that were played last in line', (tester) async {
      await player.play(c, queue: [a, b, c, d]);
      expect(upNext(), ['d', 'a', 'b']);
      player.moveUpNext(0, 1);
      expect(upNext(), ['a', 'd', 'b']);

      // Goes back to the same song as before the move.
      await player.previous();
      expect(now(), 'b');
    });

    clockTest('works when the current song is not in it', (tester) async {
      await player.play(d, queue: [a, b, c]);
      player.moveUpNext(0, 2);

      expect(upNext(), ['b', 'c', 'a']);
      expect(now(), 'd');
    });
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

  group('with a real engine\'s troubles', () {
    late FakeAudioEngine engine;
    late List<PlaybackFailure> failures;

    setUp(() {
      engine = FakeAudioEngine();
      settings = InMemorySettingsRepository();
      downloads = SimulatedDownloadRepository(settings);
      history = InMemoryHistoryRepository();
      player = PlaybackRepository(engine, downloads, settings, history);
      failures = [];
      player.failures.listen(failures.add);
    });

    tearDown(() {
      player.dispose();
      downloads.dispose();
      history.dispose();
      settings.dispose();
    });

    test('pausing while a song is still loading keeps it paused', () async {
      engine.gates['a'] = Completer();
      final playing = player.play(a);
      await player.toggle();
      engine.gates['a']!.complete();
      await playing;

      expect(player.current.playing, isFalse);
      expect(engine.playing, isFalse);
    });

    test('a slow song never replaces one picked after it', () async {
      engine.gates['a'] = Completer();
      final slow = player.play(a, queue: [a, b]);
      engine.length = const Duration(seconds: 99);
      await player.play(b);
      engine.length = const Duration(seconds: 11);
      engine.gates['a']!.complete();
      await slow;

      expect(now(), 'b');
      expect(player.current.length, const Duration(seconds: 99));
    });

    test('a slow song that fails late is ignored', () async {
      engine.gates['a'] = Completer();
      engine.broken.add('a');
      final slow = player.play(a, queue: [a, b, c]);
      await player.play(b);
      engine.gates['a']!.complete();
      await slow;

      expect(now(), 'b');
      expect(failures, isEmpty);
    });

    test('the real length replaces the listed one', () async {
      expect(const PlaybackState().length, isNull);
      engine.length = const Duration(seconds: 12);
      await player.play(a, queue: [a, b]);
      expect(player.current.length, const Duration(seconds: 12));

      engine.length = null;
      await player.next();
      expect(player.current.length, b.length);
    });

    test('skips a song that fails to load, and says so', () async {
      engine.broken.add('a');
      await player.play(a, queue: [a, b]);

      expect(now(), 'b');
      expect(player.current.playing, isTrue);
      expect(engine.playing, isTrue);
      expect(failures, [PlaybackFailure(a, gaveUp: false)]);
    });

    test('skips a song that breaks part way', () async {
      await player.play(a, queue: [a, b]);
      engine.failureEvents.add('cut off');
      await pumpEventQueue();

      expect(now(), 'b');
      expect(failures, [PlaybackFailure(a, gaveUp: false)]);
    });

    test('stops after three failures in a row', () async {
      engine.broken.addAll(['a', 'b', 'c']);
      await player.play(a, queue: [a, b, c]);

      expect(engine.loads, ['a', 'b', 'c']);
      expect(player.current.playing, isFalse);
      expect(player.current.buffering, isFalse);
      expect(failures.last, PlaybackFailure(c, gaveUp: true));
    });

    test('a song that plays resets the count', () async {
      engine.broken.addAll(['a', 'b']);
      await player.play(a, queue: [a, b, c]);
      engine.positions.add(const Duration(seconds: 1));
      engine.failureEvents.add('cut off');
      await pumpEventQueue();

      // c failed, then a and b: three in a row only counting from c.
      expect(engine.loads, ['a', 'b', 'c', 'a', 'b']);
      expect(failures.last, PlaybackFailure(b, gaveUp: true));
    });

    test('playing again after giving up loads the song again', () async {
      engine.broken.add('a');
      await player.play(a, queue: [a]);
      expect(player.current.playing, isFalse);
      engine
        ..broken.clear()
        ..loads.clear();

      expect(await player.toggle(), isTrue);
      expect(engine.loads, ['a']);
      expect(engine.playing, isTrue);
    });

    test('picking a song by hand starts the count over', () async {
      engine.broken.addAll(['a', 'b', 'c']);
      await player.play(a, queue: [a, b, c]);
      engine.loads.clear();
      await player.play(a);

      expect(engine.loads, hasLength(3));
    });

    test('follows a pause made by the system, and the resume after', () async {
      await player.play(a, queue: [a]);
      engine.playingChanges.add(false);
      expect(player.current.playing, isFalse);
      engine.playingChanges.add(true);
      expect(player.current.playing, isTrue);
    });

    test('shows when it is waiting for the network', () async {
      engine.gates['a'] = Completer();
      final playing = player.play(a, queue: [a]);
      expect(player.current.buffering, isTrue);
      engine.gates['a']!.complete();
      await playing;
      expect(player.current.buffering, isFalse);

      engine.bufferingChanges.add(true);
      expect(player.current.buffering, isTrue);
    });

    test('ignores where the last song was while the next one loads', () async {
      await player.play(a, queue: [a, b]);
      engine.gates['b'] = Completer();
      final skipping = player.next();
      engine.positions.add(const Duration(seconds: 8));
      expect(player.current.position, Duration.zero);
      engine.gates['b']!.complete();
      await skipping;
    });

    test('remembers what was played, not what failed or was skipped', () async {
      engine.broken.add('b');
      await player.play(a, queue: [a, b, c]);
      await player.next();
      await player.toggle();
      await player.next();

      expect(now(), 'a');
      expect(history.current, [c, a]);
    });

    test('plays a saved song from the phone', () async {
      player.dispose();
      player = PlaybackRepository(
        engine = FakeAudioEngine(),
        _SavedSongs(settings, {'b': '/songs/b.m4a'}),
        settings,
        history,
      );
      await player.play(a, queue: [a, b]);
      expect(engine.savedAt, isNull);
      // Nothing to get ready: it is here already.
      expect(engine.preloads, isEmpty);
      await player.next();
      expect(engine.savedAt, '/songs/b.m4a');
    });

    test('gets the next song ready while one plays', () async {
      await player.play(a, queue: [a, b, c]);
      expect(engine.preloads, ['b']);
    });

    test('gets another song ready when the queue puts it next', () async {
      await player.play(a, queue: [a, b, c]);
      player.moveUpNext(1, 0);
      expect(engine.preloads, ['b', 'c']);

      // Still the same song next, so nothing to do.
      player.addToQueue(track('d'));
      expect(engine.preloads, ['b', 'c']);
    });
  });
}

class _SavedSongs extends SimulatedDownloadRepository {
  _SavedSongs(super.settings, this._paths);

  final Map<String, String> _paths;

  @override
  String? pathOf(String trackId) => _paths[trackId];
}
