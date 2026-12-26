import 'package:equatable/equatable.dart';

/// Where a song's audio can be read from, for now. YouTube's links expire after
/// a few hours and are sometimes revoked much sooner.
class AudioStreamLink extends Equatable {
  const AudioStreamLink({
    required this.url,
    required this.headers,
    required this.itag,
    required this.contentLength,
    this.length,
    this.expiresAt,
  });

  final Uri url;

  /// What the server expects to be sent along with a request.
  final Map<String, String> headers;

  /// YouTube's number for the format. With [contentLength] it tells whether two
  /// links lead to the same file.
  final int itag;

  /// The size of the whole file in bytes.
  final int contentLength;
  final Duration? length;
  final DateTime? expiresAt;

  bool isSameFileAs(AudioStreamLink other) =>
      itag == other.itag && contentLength == other.contentLength;

  bool get isExpired => !(expiresAt?.isAfter(DateTime.now()) ?? true);

  @override
  List<Object?> get props => [
    url,
    headers,
    itag,
    contentLength,
    length,
    expiresAt,
  ];
}

abstract interface class AudioStreamResolver {
  /// Finds a new link for the song with [trackId].
  ///
  /// Throws a [SongUnavailableException] if trying again won't help.
  Future<AudioStreamLink> resolve(String trackId);
}

/// The song can't be played by anyone, or not from here: it is private,
/// removed, or blocked in this country.
class SongUnavailableException implements Exception {
  const SongUnavailableException(this.reason);

  final String reason;

  @override
  String toString() => 'Song unavailable: $reason';
}
