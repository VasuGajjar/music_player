import '../../domain/models/download.dart';
import '../../domain/models/track.dart';

/// Songs kept on this phone, keyed by track id.
abstract interface class DownloadRepository {
  Map<String, Download> get current;
  Stream<Map<String, Download>> get changes;

  /// Whether songs can be fetched right now. If not, they wait their turn.
  bool get isConnected;

  /// Where the audio of a saved song is, or null if it isn't saved.
  String? pathOf(String trackId);

  /// Starts saving [tracks], skipping any already saved or on their way. Those
  /// that failed are tried again.
  Future<void> save(Iterable<Track> tracks);

  /// Deletes a saved song, or cancels one that is still saving.
  Future<void> remove(String trackId);
  void dispose();
}
