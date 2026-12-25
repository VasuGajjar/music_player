import '../../domain/models/mood.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';

/// Music the user can discover, as opposed to what they have collected.
///
/// Lists of songs hold only songs. Music videos appear in playlists alone, and
/// there below the songs.
abstract interface class CatalogRepository {
  Future<List<Mood>> moods();

  /// Playlists that suit [mood], by kind.
  Future<List<PlaylistShelf>> moodPlaylists(Mood mood);

  /// New albums and singles, without their songs. See [playlist].
  Future<List<Playlist>> newReleases();

  /// Playlists made by YouTube Music, without their songs. See [playlist].
  Future<List<Playlist>> curatedPlaylists();

  /// A playlist or album with its songs, or null if there is none.
  Future<Playlist?> playlist(String id);

  Future<List<Track>> popular();
  Future<List<Track>> search(String query);

  /// Songs to offer when filling a playlist: similar to [seed], if given.
  Future<List<Track>> suggestions({Track? seed});
}
