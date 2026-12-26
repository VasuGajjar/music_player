import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../domain/models/track.dart';
import '../../core/cubit/watching_cubit.dart';

/// Songs that could still go on a playlist. Null while loading.
class AddSongsCubit extends WatchingCubit<List<Track>?> {
  AddSongsCubit(
    this._playlistId, {
    required this._catalog,
    required this._library,
  }) : super(null) {
    watch([_library.changes], _refresh);
  }

  final String _playlistId;
  final CatalogRepository _catalog;
  final LibraryRepository _library;

  List<Track>? _suggestions;

  Future<void> load() async {
    try {
      final songs = _library.current.own
          .where((p) => p.id == _playlistId)
          .expand((p) => p.tracks);
      _suggestions = await _catalog.suggestions(seed: songs.lastOrNull);
    } on Object catch (error, stackTrace) {
      _suggestions = const [];
      if (!isClosed) addError(error, stackTrace);
    }
    if (!isClosed) _refresh();
  }

  Future<void> add(Track track) => _library.addTrack(_playlistId, track);

  void _refresh() {
    final suggestions = _suggestions;
    if (suggestions == null) return;
    final playlist = _library.current.own
        .where((p) => p.id == _playlistId)
        .firstOrNull;
    emit([
      for (final track in suggestions)
        if (playlist == null || !playlist.contains(track)) track,
    ]);
  }
}
