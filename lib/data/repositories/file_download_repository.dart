import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../domain/models/download.dart';
import '../../domain/models/track.dart';
import '../services/network_monitor.dart';
import '../services/resuming_audio_reader.dart';
import 'download_repository.dart';
import 'observed.dart';
import 'settings_repository.dart';

/// Keeps songs as files in [folder], a few at a time.
///
/// A song that is interrupted, by a lost connection or the app closing, stays
/// in a `.part` file and continues from there.
class FileDownloadRepository implements DownloadRepository {
  FileDownloadRepository({
    required this.folder,
    required this._reader,
    required this._web,
    required this._settings,
    required this._network,
    List<Download> initial = const [],
  }) : _downloads = Observed(
         Map.unmodifiable({for (final d in initial) d.track.id: d}),
       ) {
    _subscriptions = [
      _settings.changes.listen((_) => _sync()),
      _network.changes.listen((_) => _sync()),
    ];
    _sync();
  }

  static const _maxAtOnce = 2;

  final Directory folder;
  final ResumingAudioReader _reader;
  final http.Client _web;
  final SettingsRepository _settings;
  final NetworkMonitor _network;
  final Observed<Map<String, Download>> _downloads;
  late final List<StreamSubscription<void>> _subscriptions;

  /// Songs being fetched now, by id.
  final _jobs = <String, _Job>{};

  @override
  Map<String, Download> get current => _downloads.value;

  @override
  Stream<Map<String, Download>> get changes => _downloads.changes;

  @override
  bool get isConnected => switch (_network.current) {
    _ when _settings.current.offline => false,
    Network.none => false,
    Network.metered => !_settings.current.wifiOnly,
    Network.unmetered => true,
  };

  @override
  String? pathOf(String trackId) =>
      current[trackId]?.isComplete ?? false ? _audio(trackId).path : null;

  @override
  Future<void> save(Iterable<Track> tracks) async {
    _set({
      ...current,
      for (final track in tracks)
        if (current[track.id]?.hasFailed ?? true)
          track.id: Download(track: track, percent: 0),
    });
    _sync();
  }

  @override
  Future<void> remove(String trackId) async {
    _set({...current}..remove(trackId));
    final job = _jobs[trackId]?..cancelled = true;
    await job?.finished.future;
    // It may have been asked for again in the meantime.
    if (!current.containsKey(trackId)) await _deleteFiles(trackId);
  }

  @override
  void dispose() {
    for (final job in _jobs.values) {
      job.cancelled = true;
    }
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _downloads.close();
  }

  File _audio(String id) => File('${folder.path}/$id.m4a');
  File _artwork(String id) => File('${folder.path}/$id.jpg');

  /// The size is in the name, because only the same file can be continued.
  File _part(String id, int size) => File('${folder.path}/$id.$size.part');

  /// Starts what can be started, and stops everything if nothing may run.
  void _sync() {
    if (!isConnected) {
      for (final job in _jobs.values) {
        job.cancelled = true;
      }
      return;
    }
    for (final download in current.values) {
      if (_jobs.length >= _maxAtOnce) return;
      final id = download.track.id;
      if (download.isComplete || download.hasFailed || _jobs.containsKey(id)) {
        continue;
      }
      unawaited(_run(download.track, _jobs[id] = _Job()));
    }
  }

  Future<void> _run(Track track, _Job job) async {
    final id = track.id;
    try {
      final size = await _fetchAudio(id, job);
      if (job.cancelled) return;
      final artwork = await _fetchArtwork(track);
      if (job.cancelled) return;
      _update(
        id,
        (download) => download.copyWith(
          track: artwork == null ? null : track.withArtwork(artwork),
          percent: 100,
          megabytes: (size / 1e6).ceil(),
        ),
      );
    } on Exception {
      // Without a connection it isn't the song's fault: it will go on later.
      if (!job.cancelled && isConnected) {
        _update(id, (download) => download.copyWith(hasFailed: true));
      }
    } finally {
      _jobs.remove(id);
      job.finished.complete();
      if (!_downloads.isClosed) _sync();
    }
  }

  /// Fetches what is missing of a song's audio, and returns its size.
  Future<int> _fetchAudio(String id, _Job job) async {
    final audio = _audio(id);
    if (await audio.exists()) return audio.length();
    final size = (await _reader.link(id)).contentLength;
    await folder.create(recursive: true);
    final part = _part(id, size);
    final file = await part.open(mode: FileMode.append);
    try {
      var done = await file.length();
      await for (final bytes in _reader.read(id, start: done)) {
        if (job.cancelled) return done;
        await file.writeFrom(bytes);
        done += bytes.length;
        // The last percent is for the file to be in place.
        final percent = (done * 100 ~/ size).clamp(0, 99);
        if (percent != current[id]?.percent) {
          _update(id, (download) => download.copyWith(percent: percent));
        }
      }
    } finally {
      await file.close();
    }
    if (!job.cancelled) await part.rename(audio.path);
    return size;
  }

  /// Keeps the picture too, so it shows without a connection. Going without is
  /// no reason to fail.
  Future<String?> _fetchArtwork(Track track) async {
    final url = track.artworkUrl;
    if (url == null || !url.startsWith('http')) return null;
    try {
      final response = await _web
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final file = _artwork(track.id);
      await file.writeAsBytes(response.bodyBytes);
      return file.uri.toString();
    } on Exception {
      return null;
    }
  }

  Future<void> _deleteFiles(String id) async {
    if (!await folder.exists()) return;
    await for (final file in folder.list()) {
      if (file.uri.pathSegments.last.startsWith('$id.')) await file.delete();
    }
  }

  void _update(String id, Download Function(Download) change) {
    final download = current[id];
    if (download != null) _set({...current, id: change(download)});
  }

  void _set(Map<String, Download> downloads) {
    if (!_downloads.isClosed) {
      _downloads.value = Map.unmodifiable(downloads);
    }
  }
}

class _Job {
  bool cancelled = false;
  final finished = Completer<void>();
}
