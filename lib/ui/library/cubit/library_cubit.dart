import '../../../data/repositories/library_repository.dart';
import '../../../domain/models/playlist.dart';
import '../../core/cubit/watching_cubit.dart';

/// Every playlist in the library: the user's own, then those they added.
class LibraryCubit extends WatchingCubit<List<Playlist>> {
  LibraryCubit(this._library) : super(_playlists(_library)) {
    watch([_library.changes], () => emit(_playlists(_library)));
  }

  final LibraryRepository _library;

  static List<Playlist> _playlists(LibraryRepository library) => [
    ...library.current.own,
    ...library.current.added,
  ];

  /// See [LibraryRepository.createPlaylist].
  Future<Playlist> createPlaylist({
    required String name,
    required bool friendsCanAdd,
  }) => _library.createPlaylist(name: name, friendsCanAdd: friendsCanAdd);
}
