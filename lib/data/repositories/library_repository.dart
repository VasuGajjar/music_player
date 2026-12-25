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

  Future<void> addTrack(String playlistId, Track track);
  Future<void> addMember(String playlistId, Member member);
  Future<void> updateSharing(
    String playlistId, {
    bool? friendsCanAdd,
    bool? requiresSignIn,
  });

  /// Adds a YouTube Music playlist to the library, or takes it out.
  Future<void> setAdded(Playlist playlist, {required bool added});

  Future<void> toggleLike(String trackId);
  void dispose();
}
