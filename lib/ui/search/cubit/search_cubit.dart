import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/download_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/models/mood.dart';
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

  /// Numbers each load, so a slow answer can't overwrite a newer one.
  int _latest = 0;

  List<Mood> get moods => _catalog.moods;

  Future<void> search(String query) {
    if (query == state.query) return Future.value();
    emit(state.copyWith(query: query));
    return load();
  }

  Future<void> load() async {
    final request = ++_latest;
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
      final results = state.hasQuery
          ? await _catalog.search(state.query)
          : await _catalog.popular();
      if (isClosed || request != _latest) return;
      emit(state.copyWith(status: LoadStatus.ready, results: results));
    } on Object catch (error, stackTrace) {
      if (isClosed || request != _latest) return;
      addError(error, stackTrace);
      emit(state.copyWith(status: LoadStatus.failure));
    }
  }

  List<Track> _searchSaved() => [
    for (final download in _downloads.current.values)
      if (download.isComplete && download.track.matches(state.query))
        download.track,
  ];
}
