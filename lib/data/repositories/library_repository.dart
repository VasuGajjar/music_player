import '../../domain/models/library.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';

abstract interface class LibraryRepository {
  Library get current;
  Stream<Library> get changes;

  /// Creates an empty playlist and lists it first. A blank [name] becomes
  /// "New playlist".
  Future<Playlist> createPlaylist({
    required String name,
    required bool friendsCanAdd,
  });

  /// Renames one of the user's playlists. A blank [name] changes nothing.
  Future<void> renamePlaylist(String playlistId, String name);
  Future<void> deletePlaylist(String playlistId);

  Future<void> addTrack(String playlistId, Track track);
  Future<void> removeTrack(String playlistId, String trackId);
  Future<void> addMember(String playlistId, Member member);
  Future<void> updateSharing(
    String playlistId, {
    bool? friendsCanAdd,
    bool? requiresSignIn,
  });

  /// Adds a YouTube Music playlist to the library, or takes it out.
  Future<void> setAdded(Playlist playlist, {required bool added});

  Future<void> toggleLike(String trackId);

  /// Puts [library] in the place of everything here.
  Future<void> replace(Library library);
  void dispose();
}
