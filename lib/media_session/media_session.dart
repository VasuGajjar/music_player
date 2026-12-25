import 'dart:async';

import 'package:audio_service/audio_service.dart' as system;

import '../data/repositories/playback_repository.dart';
import '../domain/models/playback_state.dart';

/// Playback as the rest of the phone sees it: the notification, the lock
/// screen, headphone buttons, a car or a watch.
///
/// Like a screen, it shows what [PlaybackRepository] says and passes on what
/// is tapped. Android draws all of it.
class MediaSession extends system.BaseAudioHandler {
  MediaSession(this._playback) {
    _playback.changes.listen(_onChange);
  }

  /// Announces [playback] to the system, and keeps it playing while the app is
  /// in the background.
  static Future<void> start(PlaybackRepository playback) =>
      system.AudioService.init(
        builder: () => MediaSession(playback),
        config: const system.AudioServiceConfig(
          androidNotificationChannelId: 'com.vasugajjar.music_player.playback',
          androidNotificationChannelName: 'Playback',
          androidNotificationIcon: 'drawable/ic_stat_music',
          androidNotificationOngoing: true,
        ),
      );

  final PlaybackRepository _playback;
  PlaybackState _shown = const PlaybackState();

  @override
  Future<void> play() async {
    if (!_playback.current.playing) await _playback.toggle();
  }

  @override
  Future<void> pause() async {
    if (_playback.current.playing) await _playback.toggle();
  }

  @override
  Future<void> skipToNext() => _playback.next();

  @override
  Future<void> skipToPrevious() => _playback.previous();

  @override
  Future<void> seek(Duration position) => _playback.seek(position);

  @override
  Future<void> stop() async {
    await pause();
    // Takes the notification away.
    playbackState.add(system.PlaybackState());
    await super.stop();
  }

  /// The app was swiped away. Music that plays goes on.
  @override
  Future<void> onTaskRemoved() async {
    if (!_playback.current.playing) await stop();
  }

  void _onChange(PlaybackState state) {
    final before = _shown;
    _shown = state;
    if (state.track != before.track || state.length != before.length) {
      _showSong(state);
    }
    // The system counts along by itself, so it only needs to hear of jumps.
    final step = state.position - before.position;
    final jumped = step.isNegative || step > const Duration(seconds: 2);
    final changed =
        state.copyWith(position: Duration.zero) !=
        before.copyWith(position: Duration.zero);
    if (jumped || changed) _showState(state);
  }

  void _showSong(PlaybackState state) {
    final track = state.track;
    if (track == null) return;
    mediaItem.add(
      system.MediaItem(
        id: track.id,
        title: track.title,
        artist: track.artist,
        // Without it there is no seek bar.
        duration: state.length,
        artUri: switch (track.artworkUrl) {
          final url? => Uri.parse(url),
          null => null,
        },
      ),
    );
  }

  void _showState(PlaybackState state) => playbackState.add(
    system.PlaybackState(
      controls: [
        system.MediaControl.skipToPrevious,
        if (state.playing)
          system.MediaControl.pause
        else
          system.MediaControl.play,
        system.MediaControl.skipToNext,
      ],
      systemActions: const {system.MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: switch (state) {
        PlaybackState(track: null) => system.AudioProcessingState.idle,
        PlaybackState(buffering: true) => system.AudioProcessingState.buffering,
        _ => system.AudioProcessingState.ready,
      },
      playing: state.playing,
      updatePosition: state.position,
    ),
  );
}
