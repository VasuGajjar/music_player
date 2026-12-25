import 'package:equatable/equatable.dart';

import '../../../data/repositories/download_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/models/download.dart';
import '../../../domain/models/track.dart';
import '../cubit/watching_cubit.dart';

enum SaveOutcome { started, removed, offline }

class DownloadsState extends Equatable {
  const DownloadsState(this._byTrackId);

  final Map<String, Download> _byTrackId;

  /// How much of a song is on this phone, or null if it isn't being kept.
  int? percentOf(Track track) => _byTrackId[track.id]?.percent;

  bool isSaved(Track track) => _byTrackId[track.id]?.isComplete ?? false;

  /// Songs saved or on their way.
  List<Track> get onPhone => [for (final d in _byTrackId.values) d.track];

  List<Track> get saved => [for (final d in _saved) d.track];

  int get megabytes => _saved.fold(0, (sum, d) => sum + d.megabytes);

  Iterable<Download> get _saved => _byTrackId.values.where((d) => d.isComplete);

  @override
  List<Object?> get props => [_byTrackId];
}

/// What is saved on this phone.
class DownloadsCubit extends WatchingCubit<DownloadsState> {
  DownloadsCubit(this._downloads, this._settings)
    : super(DownloadsState(_downloads.current)) {
    watch([_downloads.changes], () => emit(DownloadsState(_downloads.current)));
  }

  final DownloadRepository _downloads;
  final SettingsRepository _settings;

  /// Saves [track], or removes it if it is already here or on its way.
  Future<SaveOutcome> toggle(Track track) async {
    if (state.percentOf(track) != null) {
      await _downloads.remove(track.id);
      return SaveOutcome.removed;
    }
    return await saveAll([track]) ? SaveOutcome.started : SaveOutcome.offline;
  }

  /// Returns false, saving nothing, when offline.
  Future<bool> saveAll(List<Track> tracks) async {
    if (_settings.current.offline) return false;
    await _downloads.save(tracks);
    return true;
  }
}
