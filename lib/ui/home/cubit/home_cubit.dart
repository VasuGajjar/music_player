import 'package:equatable/equatable.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/download_repository.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/models/playlist.dart';
import '../../../domain/models/track.dart';
import '../../core/cubit/watching_cubit.dart';
import '../../core/load_status.dart';

part 'home_state.dart';

class HomeCubit extends WatchingCubit<HomeState> {
  HomeCubit({
    required this._catalog,
    required this._library,
    required this._downloads,
    required this._settings,
  }) : super(
         HomeState(
           offline: _settings.current.offline,
           playlists: _shortcuts(_library),
           saved: _saved(_downloads),
         ),
       ) {
    watch(
      [_library.changes, _downloads.changes, _settings.changes],
      () => emit(
        state.copyWith(
          offline: _settings.current.offline,
          playlists: _shortcuts(_library),
          saved: _saved(_downloads),
        ),
      ),
    );
  }

  static const _maxShortcuts = 3;

  final CatalogRepository _catalog;
  final LibraryRepository _library;
  final DownloadRepository _downloads;
  final SettingsRepository _settings;

  static List<Playlist> _shortcuts(LibraryRepository library) =>
      library.current.own.take(_maxShortcuts).toList();

  static List<Track> _saved(DownloadRepository downloads) => [
    for (final download in downloads.current.values)
      if (download.isComplete) download.track,
  ];

  /// Loads everything that comes from the catalogue.
  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading));
    try {
      final (newReleases, curated, recentlyPlayed) = await (
        _catalog.newReleases(),
        _catalog.curatedPlaylists(),
        _catalog.recentlyPlayed(),
      ).wait;
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LoadStatus.ready,
          newReleases: newReleases,
          curated: curated,
          recentlyPlayed: recentlyPlayed,
        ),
      );
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(state.copyWith(status: LoadStatus.failure));
    }
  }
}
