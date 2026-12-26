import 'package:equatable/equatable.dart';

import 'cover_style.dart';
import 'track.dart';

enum PlaylistSource { own, youtubeMusic }

enum MemberKind { signedIn, guest }

/// A friend who joined a playlist through its share link.
class Member extends Equatable {
  const Member({required this.name, required this.kind});

  final String name;
  final MemberKind kind;

  @override
  List<Object?> get props => [name, kind];
}

class PlaylistEntry extends Equatable {
  const PlaylistEntry({required this.track, this.addedBy});

  final Track track;

  /// Who added the song, or null when that isn't known.
  final String? addedBy;

  @override
  List<Object?> get props => [track, addedBy];
}

class Playlist extends Equatable {
  const Playlist({
    required this.id,
    required this.name,
    required this.cover,
    this.entries = const [],
    this.members = const [],
    this.source = PlaylistSource.own,
    this.friendsCanAdd = true,
    this.requiresSignIn = false,
    this.description = '',
    this.artworkUrl,
  });

  /// Unique and URL-safe: it is also the end of the share link.
  final String id;
  final String name;

  /// Stands in for [artworkUrl] until it has loaded, or if there is none.
  final CoverStyle cover;
  final String? artworkUrl;

  /// What YouTube Music says about it, such as "Album • Daft Punk".
  final String description;
  final List<PlaylistEntry> entries;
  final List<Member> members;
  final PlaylistSource source;
  final bool friendsCanAdd;
  final bool requiresSignIn;

  bool get isOwn => source == PlaylistSource.own;

  List<Track> get tracks => [for (final entry in entries) entry.track];

  bool contains(Track track) => entries.any((e) => e.track.id == track.id);

  Playlist copyWith({
    String? id,
    String? name,
    List<PlaylistEntry>? entries,
    List<Member>? members,
    bool? friendsCanAdd,
    bool? requiresSignIn,
  }) => Playlist(
    id: id ?? this.id,
    name: name ?? this.name,
    cover: cover,
    entries: entries ?? this.entries,
    members: members ?? this.members,
    source: source,
    description: description,
    artworkUrl: artworkUrl,
    friendsCanAdd: friendsCanAdd ?? this.friendsCanAdd,
    requiresSignIn: requiresSignIn ?? this.requiresSignIn,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    cover,
    entries,
    members,
    source,
    friendsCanAdd,
    requiresSignIn,
    description,
    artworkUrl,
  ];
}

/// Playlists that belong together, such as the kinds of jazz.
class PlaylistShelf extends Equatable {
  const PlaylistShelf({required this.title, required this.playlists});

  final String title;
  final List<Playlist> playlists;

  @override
  List<Object?> get props => [title, playlists];
}
