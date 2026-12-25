import '../../domain/models/track.dart';

/// Plays one track at a time. Queueing lives in `PlaybackRepository`.
///
/// Shaped after `just_audio`'s `AudioPlayer`, so a real engine can slot in.
abstract interface class AudioEngine {
  /// The position of the loaded track, while it plays.
  Stream<Duration> get position;

  /// Fires when the loaded track reaches its end.
  Stream<void> get completed;

  Future<void> load(Track track, {Duration position = Duration.zero});

  /// Completes once playback has started. (`just_audio`'s own `play` waits
  /// until it stops, so don't await that one here.)
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  void dispose();
}
