import 'package:equatable/equatable.dart';

import 'cover_style.dart';

class Track extends Equatable {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.length,
    required this.mood,
    required this.cover,
  });

  final String id;
  final String title;
  final String artist;
  final Duration length;
  final String mood;
  final CoverStyle cover;

  /// Whether [query] appears in the title, artist or mood.
  bool matches(String query) =>
      '$title $artist $mood'.toLowerCase().contains(query.trim().toLowerCase());

  @override
  List<Object?> get props => [id, title, artist, length, mood, cover];
}
