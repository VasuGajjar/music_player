import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/download_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/models/artist.dart';
import '../../../domain/models/mood.dart';
import '../../../domain/models/playlist.dart';
import '../../../domain/models/track.dart';
import '../../core/cubit/watching_cubit.dart';
import '../../core/load_status.dart';

part 'search_state.dart';

/// Searches the catalogue, or only saved songs while offline.
class SearchCubit extends WatchingCubit<SearchState> {
  SearchCubit({
    required this._catalog,
    required this._downloads,
    required this._settings,
  }) : super(SearchState(offline: _settings.current.offline)) {
    watch([_settings.changes], load);
    watch([_downloads.changes], () {
      if (state.offline) unawaited(load());
    });
  }

  final CatalogRepository _catalog;
  final DownloadRepository _downloads;
  final SettingsRepository _settings;

  static const _pause = Duration(milliseconds: 350);

  Timer? _typing;

  /// Numbers each load, so a slow answer can't overwrite a newer one.
  int _latest = 0;

  /// Searches once there has been a short pause in the typing.
  void search(String query) {
    if (query == state.query) return;
    _typing?.cancel();
    emit(state.copyWith(query: query));
    if (state.offline || !state.hasQuery) {
      unawaited(load());
      return;
    }
    // Whatever is still on its way answers an older question.
    _latest++;
    emit(state.copyWith(status: LoadStatus.loading));
    _typing = Timer(_pause, load);
  }

  /// Looks for [kind] from now on, starting with the current query.
  void pick(SearchKind kind) {
    if (kind == state.kind) return;
    _typing?.cancel();
    emit(state.copyWith(kind: kind));
    unawaited(load());
  }

  Future<void> load() async {
    final request = ++_latest;
    unawaited(_loadMoods());
    final offline = _settings.current.offline;
    if (offline) {
      emit(
        state.copyWith(
          offline: true,
          status: LoadStatus.ready,
          results: _searchSaved(),
        ),
      );
      return;
    }

    emit(state.copyWith(offline: false, status: LoadStatus.loading));
    try {
      final SearchState found;
      switch (state.searched) {
        case SearchKind.songs:
          final results = state.hasQuery
              ? await _catalog.search(state.query)
              : await _catalog.popular();
          found = state.copyWith(results: results);
        case SearchKind.artists:
          final artists = await _catalog.searchArtists(state.query);
          found = state.copyWith(artists: artists);
        case SearchKind.playlists:
          final playlists = await _catalog.searchPlaylists(state.query);
          found = state.copyWith(playlists: playlists);
        case SearchKind.videos:
          final videos = await _catalog.searchVideos(state.query);
          found = state.copyWith(videos: videos);
      }
      if (isClosed || request != _latest) return;
      emit(found.copyWith(status: LoadStatus.ready));
    } on Object catch (error, stackTrace) {
      if (isClosed || request != _latest) return;
      addError(error, stackTrace);
      emit(state.copyWith(status: LoadStatus.failure));
    }
  }

  /// Moods are an extra: without them, search still works.
  Future<void> _loadMoods() async {
    if (state.moods.isNotEmpty || _settings.current.offline) return;
    try {
      final moods = await _catalog.moods();
      if (!isClosed) emit(state.copyWith(moods: moods));
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() {
    _typing?.cancel();
    return super.close();
  }

  List<Track> _searchSaved() => [
    for (final download in _downloads.current.values)
      if (download.isComplete && download.track.matches(state.query))
        download.track,
  ];
}
