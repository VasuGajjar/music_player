import 'package:equatable/equatable.dart';

import 'artist.dart';
import 'cover_style.dart';

class Track extends Equatable {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.cover,
    this.length,
    this.mood = '',
    this.artworkUrl,
    this.isVideo = false,
    this.artists = const [],
  });

  final String id;
  final String title;

  /// Who made it, as one line: "Daft Punk & Julian Casablancas".
  final String artist;

  /// Those in [artist] who have a page. Empty when that isn't known, as for
  /// songs saved by an older version of the app.
  final List<Artist> artists;

  /// Null when the list it came from didn't say.
  final Duration? length;
  final String mood;

  /// Stands in for [artworkUrl] until it has loaded, or if there is none.
  final CoverStyle cover;
  final String? artworkUrl;

  /// Whether this is a music video, whose sound may differ from the song's.
  final bool isVideo;

  /// Whether [query] appears in the title, artist or mood.
  bool matches(String query) =>
      '$title $artist $mood'.toLowerCase().contains(query.trim().toLowerCase());

  Track withArtwork(String url) => Track(
    id: id,
    title: title,
    artist: artist,
    length: length,
    mood: mood,
    cover: cover,
    artworkUrl: url,
    isVideo: isVideo,
    artists: artists,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    artist,
    length,
    mood,
    cover,
    artworkUrl,
    isVideo,
    artists,
  ];
}
