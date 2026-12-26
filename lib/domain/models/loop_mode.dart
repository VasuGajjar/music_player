/// What happens when the queue, or the song, is over.
enum LoopMode {
  /// After its last song, the queue starts over.
  queue,

  /// The current song plays again and again.
  song,

  /// Playback stops after the last song in the queue.
  off;

  /// The mode that a tap on the loop button leads to.
  LoopMode get next => values[(index + 1) % values.length];
}
