import 'package:flutter/services.dart';

import 'audio_stream_resolver.dart';

/// Finds a song's audio through NewPipeExtractor, which only exists for
/// Android. The other end is `YouTubeStreams.kt`.
class NewPipeStreamResolver implements AudioStreamResolver {
  const NewPipeStreamResolver();

  static const channel = MethodChannel(
    'com.vasugajjar.music_player/youtube_streams',
  );

  @override
  Future<AudioStreamLink> resolve(String trackId) async {
    final Map<String, Object?> stream;
    try {
      stream = (await channel.invokeMapMethod('resolve', trackId))!;
    } on PlatformException catch (e) {
      if (e.code == 'unavailable') {
        throw SongUnavailableException(e.message ?? '');
      }
      rethrow;
    }
    final url = Uri.parse(stream['url']! as String);
    final milliseconds = stream['durationMs'] as int? ?? 0;
    final expiry = int.tryParse(url.queryParameters['expire'] ?? '');
    return AudioStreamLink(
      url: url,
      headers: (stream['headers']! as Map).cast(),
      itag: stream['itag']! as int,
      contentLength: stream['contentLength']! as int,
      length: milliseconds > 0 ? Duration(milliseconds: milliseconds) : null,
      expiresAt: expiry == null
          ? null
          // Leave room to play the whole song.
          : DateTime.fromMillisecondsSinceEpoch(
              expiry * 1000,
            ).subtract(const Duration(minutes: 20)),
    );
  }
}
