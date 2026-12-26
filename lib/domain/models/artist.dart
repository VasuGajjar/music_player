import 'package:equatable/equatable.dart';

import 'cover_style.dart';

/// A singer, band or producer. As credited on a song, only [id] and [name] are
/// known.
class Artist extends Equatable {
  const Artist({
    required this.id,
    required this.name,
    this.description = '',
    this.artworkUrl,
  });

  final String id;
  final String name;

  /// How well known they are, such as "72.2M monthly audience".
  final String description;
  final String? artworkUrl;

  /// Stands in for [artworkUrl] until it has loaded, or if there is none.
  CoverStyle get cover => CoverStyle.forId(id);

  @override
  List<Object?> get props => [id, name, description, artworkUrl];
}
