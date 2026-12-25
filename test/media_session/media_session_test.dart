import 'dart:async';

import 'package:audio_service/audio_service.dart' as system;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_history_repository.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/repositories/playback_repository.dart';
import 'package:music_player/data/repositories/simulated_download_repository.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/track.dart';
import 'package:music_player/media_session/media_session.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/tracks.dart';

const _song = Track(
  id: 'song',
  title: 'Low Sun',
  artist: 'Mira Vale',
  cover: CoverStyle.sunset,
  artworkUrl: 'https://art.test/low-sun',
);

void main() {
  late FakeAudioEngine engine;
  late PlaybackRepository playback;
  late MediaSession session;

  setUp(() {
    engine = FakeAudioEngine();
    final settings = InMemorySettingsRepository();
    final downloads = SimulatedDownloadRepository(settings);
    final history = InMemoryHistoryRepository();
    playback = PlaybackRepository(engine, downloads, settings, history);
    session = MediaSession(playback);
    addTearDown(playback.dispose);
    addTearDown(downloads.dispose);
    addTearDown(history.dispose);
    addTearDown(settings.dispose);
  });

  system.PlaybackState shown() => session.playbackState.value;

  test('shows nothing before anything has played', () {
    expect(session.mediaItem.value, isNull);
    expect(shown().processingState, system.AudioProcessingState.idle);
  });

  test('shows the song, its picture and its length', () async {
    engine.length = const Duration(seconds: 232);
    await playback.play(_song, queue: [_song]);
    await pumpEventQueue();

    final item = session.mediaItem.value!;
    expect(item.title, 'Low Sun');
    expect(item.artist, 'Mira Vale');
    expect(item.duration, const Duration(seconds: 232));
    expect(item.artUri, Uri.parse('https://art.test/low-sun'));
    expect(shown().playing, isTrue);
    expect(shown().processingState, system.AudioProcessingState.ready);
    expect(shown().controls, contains(system.MediaControl.pause));
  });

  test('says when it is waiting for the network', () async {
    engine.gates['song'] = Completer();
    unawaited(playback.play(_song));
    await pumpEventQueue();
    expect(shown().processingState, system.AudioProcessingState.buffering);
  });

  test('its buttons work the player', () async {
    await playback.play(track('a'), queue: [track('a'), track('b')]);
    await session.pause();
    expect(playback.current.playing, isFalse);
    // Pressing it twice must not start the song again.
    await session.pause();
    expect(playback.current.playing, isFalse);
    await session.play();
    await session.play();
    expect(playback.current.playing, isTrue);
    await session.skipToNext();
    expect(playback.current.track!.id, 'b');
    await session.skipToPrevious();
    expect(playback.current.track!.id, 'a');
    await session.seek(const Duration(seconds: 40));
    expect(playback.current.position, const Duration(seconds: 40));
  });

  test('leaves counting the seconds to the system', () async {
    await playback.play(_song, queue: [_song]);
    await pumpEventQueue();
    var updates = 0;
    session.playbackState.skip(1).listen((_) => updates++);
    for (var second = 1; second <= 10; second++) {
      engine.positions.add(Duration(seconds: second));
    }
    await pumpEventQueue();
    expect(updates, 0);

    await playback.seek(const Duration(seconds: 90));
    await pumpEventQueue();
    expect(updates, 1);
    expect(shown().updatePosition, const Duration(seconds: 90));
  });

  test('closing the app stops a paused song, not a playing one', () async {
    await playback.play(_song, queue: [_song]);
    await pumpEventQueue();
    await session.onTaskRemoved();
    expect(playback.current.playing, isTrue);

    await session.pause();
    await pumpEventQueue();
    await session.onTaskRemoved();
    expect(shown().processingState, system.AudioProcessingState.idle);
  });
}
