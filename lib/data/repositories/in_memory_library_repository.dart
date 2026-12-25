import '../../domain/models/cover_style.dart';
import '../../domain/models/library.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';
import 'library_repository.dart';
import 'observed.dart';

class InMemoryLibraryRepository implements LibraryRepository {
  InMemoryLibraryRepository([Library initial = const Library()])
    : _library = Observed(initial);

  final Observed<Library> _library;

  @override
  Library get current => _library.value;

  @override
  Stream<Library> get changes => _library.changes;

  @override
  Future<Playlist> createPlaylist({
    required String name,
    required bool friendsCanAdd,
  }) async {
    final trimmed = name.trim();
    final playlist = Playlist(
      id: _uniqueId(trimmed),
      name: trimmed.isEmpty ? 'New playlist' : trimmed,
      cover: CoverStyle.values[current.own.length % CoverStyle.values.length],
      friendsCanAdd: friendsCanAdd,
    );
    _library.value = current.copyWith(own: [playlist, ...current.own]);
    return playlist;
  }

  @override
  Future<void> addTrack(String playlistId, Track track) async =>
      _update(playlistId, (playlist) {
        if (playlist.contains(track)) return playlist;
        return playlist.copyWith(
          entries: [
            ...playlist.entries,
            PlaylistEntry(track: track, addedBy: 'you'),
          ],
        );
      });

  @override
  Future<void> addMember(String playlistId, Member member) async =>
      _update(playlistId, (playlist) {
        if (playlist.members.any((m) => m.name == member.name)) return playlist;
        return playlist.copyWith(members: [...playlist.members, member]);
      });

  @override
  Future<void> updateSharing(
    String playlistId, {
    bool? friendsCanAdd,
    bool? requiresSignIn,
  }) async => _update(
    playlistId,
    (playlist) => playlist.copyWith(
      friendsCanAdd: friendsCanAdd,
      requiresSignIn: requiresSignIn,
    ),
  );

  @override
  Future<void> setAdded(Playlist playlist, {required bool added}) async {
    _library.value = current.copyWith(
      added: [
        for (final p in current.added)
          if (p.id != playlist.id) p,
        if (added) playlist,
      ],
    );
  }

  @override
  Future<void> toggleLike(String trackId) async {
    final liked = {...current.likedTrackIds};
    if (!liked.remove(trackId)) liked.add(trackId);
    _library.value = current.copyWith(likedTrackIds: liked);
  }

  @override
  void dispose() => _library.close();

  void _update(String playlistId, Playlist Function(Playlist) change) {
    _library.value = current.copyWith(
      own: [for (final p in current.own) p.id == playlistId ? change(p) : p],
    );
  }

  /// Turns "Road Trip!" into `road-trip`, numbering repeats. Names with no
  /// Latin letters or digits fall back to `playlist`.
  String _uniqueId(String name) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final base = slug.isEmpty ? 'playlist' : slug;
    final taken = {for (final p in current.own) p.id};
    var id = base;
    for (var n = 2; taken.contains(id); n++) {
      id = '$base-$n';
    }
    return id;
  }
}
