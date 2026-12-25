import '../../domain/models/mood.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';

/// Music the user can discover, as opposed to what they have collected.
abstract interface class CatalogRepository {
  List<Mood> get moods;

  Future<List<Track>> newReleases();
  Future<List<Track>> recentlyPlayed();
  Future<List<Track>> popular();
  Future<List<Track>> search(String query);

  /// Songs to offer when filling a playlist.
  Future<List<Track>> suggestions();

  /// Playlists made by YouTube Music.
  Future<List<Playlist>> curatedPlaylists();
}
