import '../../domain/models/artist.dart';
import '../../domain/models/cover_style.dart';
import '../../domain/models/download.dart';
import '../../domain/models/library.dart';
import '../../domain/models/loop_mode.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/settings.dart';
import '../../domain/models/track.dart';

// How models are written to files. Files outlive the app version that wrote
// them, so a new field must have a default for when it is missing.

Map<String, Object?> trackToJson(Track track) => {
  'id': track.id,
  'title': track.title,
  'artist': track.artist,
  'seconds': track.length?.inSeconds,
  'mood': track.mood,
  'cover': track.cover.name,
  'artworkUrl': track.artworkUrl,
  'isVideo': track.isVideo,
  'artists': [
    for (final artist in track.artists) {'id': artist.id, 'name': artist.name},
  ],
};

Track trackFromJson(Object? json) {
  final map = json! as Map<String, Object?>;
  final id = map['id']! as String;
  final seconds = map['seconds'] as int?;
  return Track(
    id: id,
    title: map['title']! as String,
    artist: map['artist']! as String,
    length: seconds == null ? null : Duration(seconds: seconds),
    mood: map['mood'] as String? ?? '',
    cover: _coverFromJson(map['cover'], id),
    artworkUrl: map['artworkUrl'] as String?,
    isVideo: map['isVideo'] as bool? ?? false,
    artists: [
      for (final artist in _list(map['artists']).cast<Map<String, Object?>>())
        Artist(id: artist['id']! as String, name: artist['name']! as String),
    ],
  );
}

Object? tracksToJson(List<Track> tracks) => [
  for (final track in tracks) trackToJson(track),
];

List<Track> tracksFromJson(Object? json) => [
  for (final track in json! as List) trackFromJson(track),
];

Object? libraryToJson(Library library) => {
  'own': [for (final playlist in library.own) playlistToJson(playlist)],
  'added': [for (final playlist in library.added) playlistToJson(playlist)],
  'liked': library.likedTrackIds.toList(),
};

Library libraryFromJson(Object? json) {
  final map = json! as Map<String, Object?>;
  return Library(
    own: [for (final p in _list(map['own'])) playlistFromJson(p)],
    added: [for (final p in _list(map['added'])) playlistFromJson(p)],
    likedTrackIds: _list(map['liked']).cast<String>().toSet(),
  );
}

Object? settingsToJson(Settings settings) => {
  'offline': settings.offline,
  'wifiOnly': settings.wifiOnly,
};

Settings settingsFromJson(Object? json) {
  final map = json! as Map<String, Object?>;
  const defaults = Settings();
  return Settings(
    offline: map['offline'] as bool? ?? defaults.offline,
    wifiOnly: map['wifiOnly'] as bool? ?? defaults.wifiOnly,
  );
}

/// Everything in [PlaybackState.kept].
Object? playerToJson(PlaybackState player) => {
  'track': switch (player.track) {
    null => null,
    final track => trackToJson(track),
  },
  'seconds': player.position.inSeconds,
  'queue': tracksToJson(player.queue),
  'playlist': player.sourcePlaylistId,
  'shuffle': player.shuffle,
  // The same songs as in the queue, so their ids will do.
  if (player.shuffle) 'order': [for (final track in player.inOrder) track.id],
  'loop': player.loop.name,
};

PlaybackState playerFromJson(Object? json) {
  final map = json! as Map<String, Object?>;
  const defaults = PlaybackState();
  final track = map['track'];
  final queue = tracksFromJson(map['queue'] ?? const <Object?>[]);
  final byId = {for (final track in queue) track.id: track};
  final order = map['order'] as List<Object?>?;
  return PlaybackState(
    track: track == null ? null : trackFromJson(track),
    position: Duration(seconds: map['seconds'] as int? ?? 0),
    queue: queue,
    sourcePlaylistId: map['playlist'] as String?,
    shuffle: map['shuffle'] as bool? ?? defaults.shuffle,
    loop: LoopMode.values.asNameMap()[map['loop']] ?? defaults.loop,
    inOrder: order == null ? null : [for (final id in order) ?byId[id]],
  );
}

Object? downloadsToJson(List<Download> downloads) => [
  for (final download in downloads)
    {
      'track': trackToJson(download.track),
      'percent': download.percent,
      'megabytes': download.megabytes,
      'hasFailed': download.hasFailed,
    },
];

List<Download> downloadsFromJson(Object? json) => [
  for (final map in _list(json).cast<Map<String, Object?>>())
    Download(
      track: trackFromJson(map['track']),
      percent: map['percent']! as int,
      megabytes: map['megabytes'] as int? ?? 0,
      hasFailed: map['hasFailed'] as bool? ?? false,
    ),
];

Object? playlistToJson(Playlist playlist) => {
  'id': playlist.id,
  'name': playlist.name,
  'cover': playlist.cover.name,
  'artworkUrl': playlist.artworkUrl,
  'description': playlist.description,
  'source': playlist.source.name,
  'friendsCanAdd': playlist.friendsCanAdd,
  'requiresSignIn': playlist.requiresSignIn,
  'entries': [
    for (final entry in playlist.entries)
      {'track': trackToJson(entry.track), 'addedBy': entry.addedBy},
  ],
  'members': [
    for (final member in playlist.members)
      {'name': member.name, 'kind': member.kind.name},
  ],
};

Playlist playlistFromJson(Object? json) {
  final map = json! as Map<String, Object?>;
  final id = map['id']! as String;
  return Playlist(
    id: id,
    name: map['name']! as String,
    cover: _coverFromJson(map['cover'], id),
    artworkUrl: map['artworkUrl'] as String?,
    description: map['description'] as String? ?? '',
    source: PlaylistSource.values.byName(map['source']! as String),
    friendsCanAdd: map['friendsCanAdd'] as bool? ?? true,
    requiresSignIn: map['requiresSignIn'] as bool? ?? false,
    entries: [
      for (final entry in _list(map['entries']).cast<Map<String, Object?>>())
        PlaylistEntry(
          track: trackFromJson(entry['track']),
          addedBy: entry['addedBy'] as String?,
        ),
    ],
    members: [
      for (final member in _list(map['members']).cast<Map<String, Object?>>())
        Member(
          name: member['name']! as String,
          kind: MemberKind.values.byName(member['kind']! as String),
        ),
    ],
  );
}

CoverStyle _coverFromJson(Object? name, String id) =>
    CoverStyle.values.asNameMap()[name] ?? CoverStyle.forId(id);

List<Object?> _list(Object? json) => json as List<Object?>? ?? const [];
