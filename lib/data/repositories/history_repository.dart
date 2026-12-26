import '../../domain/models/track.dart';

/// What has been played, latest first.
abstract interface class HistoryRepository {
  List<Track> get current;
  Stream<List<Track>> get changes;

  /// Puts [track] first, wherever it was before.
  void add(Track track);
  void dispose();
}
