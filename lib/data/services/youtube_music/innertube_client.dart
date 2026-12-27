import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'music_parser.dart';

/// Asks YouTube Music for its pages, the way its website does for a visitor
/// who isn't signed in.
///
/// Answers can be megabytes long, so they are read on another isolate. That is
/// why every method takes a `parse`, which must be a top-level or static
/// function: a closure would drag along whatever it was made in.
class InnerTubeClient {
  InnerTubeClient(this._client, {this._now = DateTime.now});

  static const _timeout = Duration(seconds: 15);

  /// Asks for songs only.
  static const _songsFilter = 'EgWKAQIIAWoMEA4QChADEAQQCRAF';

  /// Asks for videos only, whoever uploaded them.
  static const _videosFilter = 'EgWKAQIQAWoMEA4QChADEAQQCRAF';

  /// Asks for artists only.
  static const _artistsFilter = 'EgWKAQIgAWoMEA4QChADEAQQCRAF';

  /// Asks for playlists only: YouTube Music's own, or everybody else's.
  static const _ownPlaylistsFilter = 'EgeKAQQoADgBagwQDhAKEAMQBBAJEAU%3D';
  static const _listenersPlaylistsFilter = 'EgeKAQQoAEABagwQDhAKEAMQBBAJEAU%3D';

  final http.Client _client;
  final DateTime Function() _now;

  /// A page by its id: `VL` and a playlist's id, an album's or artist's id, or
  /// one of the site's own, such as `FEmusic_home`.
  Future<T> browse<T>(
    String pageId,
    T Function(Json) parse, {
    String? params,
  }) => _post('browse', {'browseId': pageId, 'params': ?params}, parse);

  /// The next part of a page that was too long to send at once.
  Future<T> browseMore<T>(String continuation, T Function(Json) parse) =>
      _post('browse', {'continuation': continuation}, parse);

  Future<T> searchSongs<T>(String query, T Function(Json) parse) =>
      _post('search', {'query': query, 'params': _songsFilter}, parse);

  Future<T> searchVideos<T>(String query, T Function(Json) parse) =>
      _post('search', {'query': query, 'params': _videosFilter}, parse);

  Future<T> searchArtists<T>(String query, T Function(Json) parse) =>
      _post('search', {'query': query, 'params': _artistsFilter}, parse);

  Future<T> searchPlaylists<T>(
    String query,
    T Function(Json) parse, {
    required bool byListeners,
  }) => _post('search', {
    'query': query,
    'params': byListeners ? _listenersPlaylistsFilter : _ownPlaylistsFilter,
  }, parse);

  /// An endless mix that starts from one song.
  Future<T> radio<T>(String trackId, T Function(Json) parse) => _post('next', {
    'videoId': trackId,
    'playlistId': 'RDAMVM$trackId',
    'params': 'wAEB',
    'isAudioOnly': true,
    'enablePersistentPlaylistPanel': true,
    'tunerSettingValue': 'AUTOMIX_SETTING_NORMAL',
  }, parse);

  Future<T> _post<T>(String endpoint, Json body, T Function(Json) parse) async {
    final response = await _client
        .post(
          Uri.https('music.youtube.com', '/youtubei/v1/$endpoint', {
            'prettyPrint': 'false',
          }),
          headers: const {
            'Content-Type': 'application/json',
            'Origin': 'https://music.youtube.com',
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:153.0) '
                'Gecko/20100101 Firefox/153.0',
          },
          body: jsonEncode({
            'context': {
              'client': {
                'clientName': 'WEB_REMIX',
                'clientVersion': _clientVersion,
                // Keeps "3:28" and " • " as the parser knows them.
                'hl': 'en',
              },
            },
            ...body,
          }),
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw MusicServiceException(response.statusCode);
    }
    return _parseElsewhere(response.bodyBytes, parse);
  }

  /// The site puts out a version nearly every day, named after it.
  String get _clientVersion {
    final day = _now().toUtc().toIso8601String().substring(0, 10);
    return '1.${day.replaceAll('-', '')}.01.00';
  }
}

/// Outside the class, so nothing but its arguments goes to the other isolate.
Future<T> _parseElsewhere<T>(Uint8List body, T Function(Json) parse) =>
    Isolate.run(() => parse(jsonDecode(utf8.decode(body)) as Json));

/// YouTube Music answered, but not with a page.
class MusicServiceException implements Exception {
  const MusicServiceException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'YouTube Music answered with status $statusCode';
}
