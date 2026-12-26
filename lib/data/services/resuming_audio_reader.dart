import 'dart:async';

import 'package:http/http.dart' as http;

import 'audio_stream_resolver.dart';

/// Reads a song's audio, whatever happens to the link it comes from.
///
/// YouTube cuts some links off part way, or refuses them outright. When that
/// happens this gets a new link and carries on from the same byte, so whoever
/// is reading only notices a short wait.
class ResumingAudioReader {
  ResumingAudioReader(
    this._resolver,
    this._client, {
    this._silence = const Duration(seconds: 5),
    this._waits = const [
      Duration.zero,
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
  });

  /// Attempts in a row that may bring nothing before giving up.
  static const _maxFailures = 5;
  static const _maxLinks = 20;

  final AudioStreamResolver _resolver;
  final http.Client _client;

  /// How long a server may stay quiet before it counts as cut off.
  final Duration _silence;

  /// The pause before each new attempt. The last one repeats.
  final List<Duration> _waits;

  /// Links that still work, or are being looked up, oldest first.
  final _links = <String, Future<AudioStreamLink>>{};

  /// A link to the song, looked up unless there is a good one already. Calling
  /// this ahead of time makes the song start faster.
  ///
  /// Fails like [read] does.
  Future<AudioStreamLink> link(String trackId) async {
    for (var failures = 1; ; failures++) {
      try {
        return await _link(trackId);
      } on SongUnavailableException {
        rethrow;
      } on Exception {
        if (failures >= _maxFailures) rethrow;
      }
      await _wait(failures);
    }
  }

  /// The bytes of the song from [start] up to, not including, [end].
  ///
  /// Fails with a [SongUnavailableException], or whatever went wrong last after
  /// too many attempts in a row that didn't bring a single byte.
  Stream<List<int>> read(String trackId, {int start = 0, int? end}) async* {
    AudioStreamLink? file;
    AudioStreamLink? used;
    var position = start;
    var failures = 0;

    while (true) {
      try {
        final link = await _freshLink(trackId, used);
        used = link;
        file ??= link;
        if (!link.isSameFileAs(file)) throw const _DifferentFileException();
        final stop = end ?? file.contentLength;
        if (position >= stop) return;

        // While the listener is paused so are this loop and the countdown in
        // `timeout`, so a full player isn't mistaken for a silent server.
        await for (final bytes in _request(link, position, stop)) {
          yield bytes;
          position += bytes.length;
          failures = 0;
        }
        if (position >= stop) return;
        throw const StreamCutOffException();
      } on SongUnavailableException {
        rethrow;
      } on Exception {
        failures++;
        if (failures >= _maxFailures) rethrow;
      }
      await _wait(failures);
    }
  }

  Future<AudioStreamLink> _link(String trackId) async {
    final known = _links[trackId];
    if (known != null) {
      final link = await known;
      if (!link.isExpired) return link;
    }
    // Someone else may have replaced it in the meantime.
    return identical(_links[trackId], known)
        ? _lookUp(trackId)
        : _links[trackId]!;
  }

  /// The known link, unless that is the [used] one that just failed.
  Future<AudioStreamLink> _freshLink(
    String trackId,
    AudioStreamLink? used,
  ) async {
    final known = await _link(trackId);
    return known == used ? _lookUp(trackId) : known;
  }

  Future<AudioStreamLink> _lookUp(String trackId) {
    final link = _resolver.resolve(trackId);
    _links
      ..remove(trackId)
      ..[trackId] = link;
    if (_links.length > _maxLinks) _links.remove(_links.keys.first);
    // A failed lookup isn't worth remembering.
    link.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_links[trackId], link)) _links.remove(trackId);
      },
    );
    return link;
  }

  Future<void> _wait(int failures) =>
      Future.delayed(_waits[(failures - 1).clamp(0, _waits.length - 1)]);

  Stream<List<int>> _request(AudioStreamLink link, int start, int end) async* {
    final giveUp = Completer<void>();
    try {
      final request = http.AbortableRequest(
        'GET',
        link.url,
        abortTrigger: giveUp.future,
      );
      request.headers
        ..addAll(link.headers)
        ..['Range'] = 'bytes=$start-${end - 1}';
      final response = await _client.send(request).timeout(_silence * 2);
      if (response.statusCode != 206) {
        throw StreamRefusedException(response.statusCode);
      }
      yield* response.stream.timeout(_silence);
    } finally {
      giveUp.complete();
    }
  }
}

/// The server said no.
class StreamRefusedException implements Exception {
  const StreamRefusedException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Audio stream refused with status $statusCode';
}

/// The server stopped before the end.
class StreamCutOffException implements Exception {
  const StreamCutOffException();

  @override
  String toString() => 'Audio stream ended early';
}

class _DifferentFileException implements Exception {
  const _DifferentFileException();

  @override
  String toString() => 'The new link leads to a different file';
}
