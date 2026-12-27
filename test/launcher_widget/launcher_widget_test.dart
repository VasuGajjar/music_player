import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_history_repository.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/repositories/playback_repository.dart';
import 'package:music_player/data/repositories/simulated_download_repository.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/playback_state.dart';
import 'package:music_player/domain/models/track.dart';
import 'package:music_player/launcher_widget/launcher_widget.dart';
import 'package:music_player/ui/core/theme/cover_palette.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/tracks.dart';

const _song = Track(
  id: 'song',
  title: 'Low Sun',
  artist: 'Mira Vale',
  cover: CoverStyle.sunset,
  artworkUrl: 'https://art.test/low-sun=w60-h60-l90-rj',
);
const _next = Track(
  id: 'next',
  title: 'Night Bus',
  artist: 'Arun',
  cover: CoverStyle.bus,
  artworkUrl: 'https://art.test/night-bus=w60-h60-l90-rj',
);
const _songCover = 'https://art.test/low-sun=w544-h544-l90-rj';
const _nextCover = 'https://art.test/night-bus=w544-h544-l90-rj';

/// The Android side: remembers what it was told to show, and has covers.
class _FakeLauncher {
  _FakeLauncher(this._messenger) {
    _messenger.setMockMethodCallHandler(LauncherWidget.channel, _onCall);
  }

  final TestDefaultBinaryMessenger _messenger;
  final shown = <Map<Object?, Object?>>[];
  final covers = <String, Future<Int32List?>>{};

  /// What it still shows from the last time the app ran.
  Map<String, Object?>? kept;

  Map<Object?, Object?> get now => shown.last;

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'ready':
        unawaited(attach());
      case 'show':
        shown.add(call.arguments as Map);
      case 'cover':
        return covers[call.arguments];
    }
    return null;
  }

  Future<void> attach() => _send('attach', kept);

  /// Done once Dart says it is.
  Future<void> tap(String button) => _send('tap', button);

  Future<void> _send(String method, [Object? argument]) =>
      _messenger.handlePlatformMessage(
        LauncherWidget.channel.name,
        LauncherWidget.channel.codec.encodeMethodCall(
          MethodCall(method, argument),
        ),
        null,
      );
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late FakeAudioEngine engine;
  late InMemorySettingsRepository settings;
  late PlaybackRepository playback;
  late LauncherWidget widget;
  late _FakeLauncher launcher;

  /// One colour, as Android sends it.
  Int32List picture(int argb) =>
      Int32List.fromList(List.filled(100, argb.toSigned(32)));

  Future<void> start({PlaybackState initial = const PlaybackState()}) async {
    engine = FakeAudioEngine();
    settings = InMemorySettingsRepository();
    final downloads = SimulatedDownloadRepository(settings);
    final history = InMemoryHistoryRepository();
    playback = PlaybackRepository(
      engine,
      downloads,
      settings,
      history,
      initial: initial,
    );
    widget = LauncherWidget(playback, settings, downloads);
    addTearDown(widget.dispose);
    addTearDown(playback.dispose);
    addTearDown(downloads.dispose);
    addTearDown(history.dispose);
    addTearDown(settings.dispose);
    await widget.start();
    await pumpEventQueue();
  }

  setUp(() => launcher = _FakeLauncher(messenger));
  tearDown(
    () => messenger.setMockMethodCallHandler(LauncherWidget.channel, null),
  );

  test('shows nothing before anything has played', () async {
    await start();
    expect(launcher.shown, isEmpty);
  });

  test('shows the song from last time, paused', () async {
    await start(
      initial: const PlaybackState(track: _song, queue: [_song]),
    );
    expect(launcher.now, containsPair('title', 'Low Sun'));
    expect(launcher.now, containsPair('artist', 'Mira Vale'));
    expect(launcher.now, containsPair('playing', false));
    expect(launcher.now, containsPair('waiting', false));
    expect(launcher.now, containsPair('canPlay', true));
  });

  test('follows the player, but not second by second', () async {
    await start();
    engine.gates['song'] = Completer();
    unawaited(playback.play(_song, queue: [_song]));
    await pumpEventQueue();
    expect(launcher.now, containsPair('playing', true));
    expect(launcher.now, containsPair('waiting', true));

    engine.gates['song']!.complete();
    await pumpEventQueue();
    expect(launcher.now, containsPair('waiting', false));

    final before = launcher.shown.length;
    engine.positions.add(const Duration(seconds: 1));
    engine.positions.add(const Duration(seconds: 2));
    await pumpEventQueue();
    expect(launcher.shown, hasLength(before));

    await playback.toggle();
    await pumpEventQueue();
    expect(launcher.now, containsPair('playing', false));
  });

  test('takes on the colours of the cover once that is there', () async {
    final cover = Completer<Int32List?>();
    launcher.covers[_songCover] = cover.future;
    await start();
    await playback.play(_song, queue: [_song]);
    await pumpEventQueue();
    // Those of the drawn cover, until then.
    final drawn = CoverPalette.of(CoverStyle.sunset);
    expect(launcher.now, containsPair('cover', null));
    expect(launcher.now['background'], drawn.background.toARGB32());
    expect(launcher.now['ink'], drawn.ink.toARGB32());

    cover.complete(picture(0xFFD9662B));
    await pumpEventQueue();
    final colours = await CoverPalette.fromPixels(
      Uint32List.fromList(List.filled(100, 0xFFD9662B)),
    );
    expect(launcher.now, containsPair('cover', _songCover));
    expect(launcher.now['background'], colours.background.toARGB32());
    expect(launcher.now['ink'], colours.ink.toARGB32());
  });

  test('keeps the last cover until the next song has its own', () async {
    launcher.covers[_songCover] = Future.value(picture(0xFFD9662B));
    final cover = Completer<Int32List?>();
    launcher.covers[_nextCover] = cover.future;
    await start();
    await playback.play(_song, queue: [_song, _next]);
    await pumpEventQueue();
    await playback.next();
    await pumpEventQueue();
    expect(launcher.now, containsPair('title', 'Night Bus'));
    expect(launcher.now, containsPair('cover', _songCover));

    cover.complete(picture(0xFF2B66D9));
    await pumpEventQueue();
    expect(launcher.now, containsPair('cover', _nextCover));
  });

  test('starts with the cover from last time, without asking for it', () async {
    launcher.kept = {'cover': _songCover, 'background': 0xFF112233, 'ink': 7};
    await start(
      initial: const PlaybackState(track: _song, queue: [_song, _next]),
    );
    expect(launcher.shown, hasLength(1));
    expect(launcher.now, containsPair('cover', _songCover));
    expect(launcher.now, containsPair('background', 0xFF112233));
    expect(launcher.now, containsPair('ink', 7));

    launcher.covers[_nextCover] = Future.value(picture(0xFF2B66D9));
    await playback.next();
    await pumpEventQueue();
    expect(launcher.now, containsPair('cover', _nextCover));
  });

  test('without a cover, falls back to the drawn one', () async {
    launcher.covers[_songCover] = Future.value(picture(0xFFD9662B));
    launcher.covers[_nextCover] = Future.value();
    await start();
    await playback.play(_song, queue: [_song, _next, track('bare')]);
    await pumpEventQueue();
    await playback.next();
    await pumpEventQueue();
    expect(launcher.now, containsPair('cover', null));
    expect(
      launcher.now['background'],
      CoverPalette.of(CoverStyle.bus).background.toARGB32(),
    );
    await playback.next();
    await pumpEventQueue();
    expect(
      launcher.now['background'],
      CoverPalette.of(CoverStyle.lanterns).background.toARGB32(),
    );
  });

  test('a cover that comes too late does not replace a newer one', () async {
    final late = Completer<Int32List?>();
    launcher.covers[_songCover] = late.future;
    launcher.covers[_nextCover] = Future.value(picture(0xFF2B66D9));
    await start();
    await playback.play(_song, queue: [_song, _next]);
    await pumpEventQueue();
    await playback.next();
    await pumpEventQueue();
    late.complete(picture(0xFFD9662B));
    await pumpEventQueue();
    expect(launcher.now, containsPair('title', 'Night Bus'));
    expect(launcher.now, containsPair('cover', _nextCover));
  });

  test('its buttons work the player', () async {
    await start(
      initial: const PlaybackState(track: _song, queue: [_song, _next]),
    );
    await launcher.tap('play');
    expect(playback.current.playing, isTrue);
    await launcher.tap('next');
    expect(playback.current.track, _next);
    await launcher.tap('previous');
    expect(playback.current.track, _song);
    await launcher.tap('pause');
    expect(playback.current.playing, isFalse);
  });

  test('tapping the same button twice counts once', () async {
    await start(
      initial: const PlaybackState(track: _song, queue: [_song]),
    );
    await Future.wait([launcher.tap('play'), launcher.tap('play')]);
    expect(playback.current.playing, isTrue);
    await Future.wait([launcher.tap('pause'), launcher.tap('pause')]);
    expect(playback.current.playing, isFalse);
  });

  test('says when the song needs a connection that is not wanted', () async {
    await start(
      initial: const PlaybackState(track: _song, queue: [_song]),
    );
    await settings.setOffline(true);
    await pumpEventQueue();
    expect(launcher.now, containsPair('canPlay', false));
  });

  test('keeps a tap on the song until someone listens', () async {
    await start(
      initial: const PlaybackState(track: _song, queue: [_song]),
    );
    await launcher.tap('open');
    await expectLater(widget.openings.first, completes);
  });

  test('starts over with an Android side that comes later', () async {
    messenger.setMockMethodCallHandler(LauncherWidget.channel, null);
    await start(
      initial: const PlaybackState(track: _song, queue: [_song]),
    );
    launcher = _FakeLauncher(messenger);
    await playback.play(_song, queue: [_song]);
    await pumpEventQueue();
    expect(launcher.shown, isEmpty);

    await launcher.attach();
    expect(launcher.now, containsPair('title', 'Low Sun'));
    expect(launcher.now, containsPair('playing', true));
  });
}
