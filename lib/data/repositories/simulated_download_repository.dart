import 'dart:async';

import '../../domain/models/download.dart';
import '../../domain/models/track.dart';
import 'download_repository.dart';
import 'observed.dart';
import 'settings_repository.dart';

/// Pretends to download, a quarter of a song each second. Waits while offline.
class SimulatedDownloadRepository implements DownloadRepository {
  SimulatedDownloadRepository(this._settings, {List<Download> seed = const []})
    : _downloads = Observed(
        Map.unmodifiable({for (final d in seed) d.track.id: d}),
      ) {
    _settingsChanges = _settings.changes.listen((_) => _syncTimer());
    _syncTimer();
  }

  static const _tick = Duration(seconds: 1);
  static const _firstPercent = 10;
  static const _percentPerTick = 25;
  static const _megabytesPerSong = 7;

  final SettingsRepository _settings;
  final Observed<Map<String, Download>> _downloads;
  late final StreamSubscription<void> _settingsChanges;
  Timer? _timer;

  @override
  Map<String, Download> get current => _downloads.value;

  @override
  Stream<Map<String, Download>> get changes => _downloads.changes;

  @override
  bool get isConnected => !_settings.current.offline;

  @override
  String? pathOf(String trackId) => null;

  @override
  Future<void> save(Iterable<Track> tracks) async {
    _set({
      ...current,
      for (final track in tracks)
        if (current[track.id]?.hasFailed ?? true)
          track.id: Download(
            track: track,
            percent: _firstPercent,
            megabytes: _megabytesPerSong,
          ),
    });
  }

  @override
  Future<void> remove(String trackId) async =>
      _set({...current}..remove(trackId));

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_settingsChanges.cancel());
    _downloads.close();
  }

  void _set(Map<String, Download> downloads) {
    _downloads.value = Map.unmodifiable(downloads);
    _syncTimer();
  }

  /// Runs the clock only while there is something to fetch and a connection.
  void _syncTimer() {
    final active = !_settings.current.offline && current.values.any(_isMoving);
    if (!active) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(_tick, (_) => _advance());
    }
  }

  void _advance() => _set({
    for (final MapEntry(key: id, value: download) in current.entries)
      id: _isMoving(download)
          ? download.copyWith(
              percent: (download.percent + _percentPerTick).clamp(0, 100),
            )
          : download,
  });

  static bool _isMoving(Download d) => !d.isComplete && !d.hasFailed;
}
