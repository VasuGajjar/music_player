import '../../domain/models/download.dart';
import '../../domain/models/track.dart';

/// Songs kept on this phone, keyed by track id.
abstract interface class DownloadRepository {
  Map<String, Download> get current;
  Stream<Map<String, Download>> get changes;

  /// Starts saving [tracks], skipping any already saved or on their way.
  Future<void> save(Iterable<Track> tracks);

  /// Deletes a saved song, or cancels one that is still saving.
  Future<void> remove(String trackId);
  void dispose();
}
