import '../../domain/models/artist.dart';
import '../../domain/models/artist_profile.dart';
import '../../domain/models/mood.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';

/// Music the user can discover, as opposed to what they have collected.
///
/// Lists of songs hold only songs. Music videos appear below the songs in
/// playlists, and in [searchVideos].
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

  /// Official music videos that match [query]. Some songs exist only as one.
  Future<List<Track>> searchVideos(String query);

  /// Playlists that match [query], by who made them and without their songs.
  /// See [playlist].
  Future<List<PlaylistShelf>> searchPlaylists(String query);

  Future<List<Artist>> searchArtists(String query);

  /// An artist with their music, or null if there is none.
  Future<ArtistProfile?> artist(String id);

  /// Who made [track], as far as they have a page to open. See [artist].
  Future<List<Artist>> artistsOf(Track track);

  /// Songs to offer when filling a playlist: similar to [seed], if given.
  Future<List<Track>> suggestions({Track? seed});
}
