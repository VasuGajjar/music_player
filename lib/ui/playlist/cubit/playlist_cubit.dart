import 'package:equatable/equatable.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../domain/models/playlist.dart';
import '../../../domain/models/track.dart';
import '../../core/cubit/watching_cubit.dart';

part 'playlist_state.dart';

/// One playlist, whether it is the user's own or YouTube Music's.
class PlaylistCubit extends WatchingCubit<PlaylistState> {
  PlaylistCubit(this.id, {required this._library, required this._catalog})
    : super(const PlaylistState()) {
    watch([_library.changes], _refresh);
  }

  final String id;
  final LibraryRepository _library;
  final CatalogRepository _catalog;

  /// From the catalogue, if it isn't the user's own.
  Playlist? _found;

  /// Set once the user deletes it from here, so it stays in view on the way
  /// out.
  bool _isLeaving = false;

  Future<void> load() async {
    _refresh();
    if (state.playlist != null) return;
    emit(const PlaylistState());
    try {
      _found = await _catalog.playlist(id);
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(const PlaylistState(hasFailed: true));
      return;
    }
    if (isClosed) return;
    _refresh();
    if (state.playlist == null) emit(const PlaylistState(isMissing: true));
  }

  /// Adds a YouTube Music playlist to the library or takes it out. Returns
  /// whether it is there now.
  Future<bool> toggleAdded() async {
    final added = !state.isAdded;
    await _library.setAdded(state.playlist!, added: added);
    return added;
  }

  Future<void> rename(String name) => _library.renamePlaylist(id, name);

  Future<void> removeTrack(Track track) => _library.removeTrack(id, track.id);

  Future<void> delete() {
    _isLeaving = true;
    return _library.deletePlaylist(id);
  }

  Future<void> setFriendsCanAdd(bool value) =>
      _library.updateSharing(id, friendsCanAdd: value);

  Future<void> setRequiresSignIn(bool value) =>
      _library.updateSharing(id, requiresSignIn: value);

  void _refresh() {
    if (_isLeaving) return;
    final library = _library.current;
    final added = library.added.where((p) => p.id == id).firstOrNull;
    // Keep an added playlist at hand, so it stays open after being taken out.
    _found ??= added;
    final playlist = library.own.where((p) => p.id == id).firstOrNull ?? _found;
    if (playlist == null) {
      if (state.playlist != null) emit(const PlaylistState(isDeleted: true));
      return;
    }
    emit(PlaylistState(playlist: playlist, isAdded: added != null));
  }
}
