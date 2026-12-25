import '../../domain/models/track.dart';

/// Plays one track at a time. Queueing lives in `PlaybackRepository`.
abstract interface class AudioEngine {
  /// The position of the loaded track, while it plays.
  Stream<Duration> get position;

  /// Fires when the loaded track reaches its end.
  Stream<void> get completed;

  /// Fires when playing starts or stops, whoever asked for it. The system does
  /// too: for a phone call, or when headphones are unplugged.
  Stream<bool> get playingChanged;

  /// Whether the loaded track has run out of audio to play for now.
  Stream<bool> get buffering;

  /// Fires when the loaded track can't go on.
  Stream<Object> get failures;

  /// Loads [track], replacing the last one. Returns its length if known, and
  /// throws if it can't be played.
  ///
  /// Pass the path of its audio as [savedAt] if it is on this phone.
  Future<Duration?> load(
    Track track, {
    String? savedAt,
    Duration position = Duration.zero,
  });

  /// Makes a later [load] of [track] faster, if possible. Never throws.
  Future<void> preload(Track track);

  /// Completes once playback has been asked for, not when it ends.
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  void dispose();
}
