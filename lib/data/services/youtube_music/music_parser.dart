import '../../../domain/models/artist.dart';
import '../../../domain/models/artist_profile.dart';
import '../../../domain/models/cover_style.dart';
import '../../../domain/models/mood.dart';
import '../../../domain/models/playlist.dart';
import '../../../domain/models/track.dart';

/// Turns YouTube Music's answers into the app's models.
///
/// Those answers describe a web page, not data, and change without notice. So
/// this looks for the parts it knows wherever they are, and leaves out what it
/// can't make sense of instead of failing.
typedef Json = Map<String, Object?>;

/// A titled row of things on a page. Usually all of one kind.
class MusicShelf {
  const MusicShelf({
    this.title = '',
    this.link,
    this.tracks = const [],
    this.playlists = const [],
    this.moods = const [],
  });

  final String title;

  /// The page behind the title, which tells shelves apart in any language.
  final String? link;
  final List<Track> tracks;

  /// Playlists and albums.
  final List<Playlist> playlists;
  final List<Mood> moods;
}

/// The top of a playlist's or album's page.
class MusicHeader {
  const MusicHeader({
    required this.title,
    required this.artist,
    required this.author,
    required this.description,
    this.artists = const [],
    this.artworkUrl,
  });

  final String title;

  /// Empty for playlists.
  final String artist;

  /// Those in [artist] who have a page.
  final List<Artist> artists;

  /// Who made the playlist. Empty for albums.
  final String author;
  final String description;
  final String? artworkUrl;
}

List<MusicShelf> parseShelves(Json page) => [
  for (final shelf in _all(page, 'musicCarouselShelfRenderer'))
    MusicShelf(
      title: _text(_first(_at(shelf, ['header']), 'title')),
      link: _string(_first(_at(shelf, ['header']), 'browseId')),
      tracks: parseTracks(shelf),
      playlists: [
        for (final item in _all(shelf, 'musicTwoRowItemRenderer'))
          ?_playlist(item),
      ],
      moods: [
        for (final item in _all(shelf, 'musicNavigationButtonRenderer'))
          ?_mood(item),
      ],
    ),
];

/// Every song and video in [page], in order and without repeats. Podcasts, and
/// anything else that isn't clearly music, are left out.
///
/// An album's own page leaves out what all its songs share, so that can be
/// given as [artist], [artists] and [artworkUrl].
List<Track> parseTracks(
  Object? page, {
  String artist = '',
  List<Artist> artists = const [],
  String? artworkUrl,
}) {
  final tracks = <String, Track>{};
  for (final track in [
    for (final row in _all(page, 'musicResponsiveListItemRenderer'))
      ?_listed(row, artist, artists, artworkUrl),
    for (final row in _all(page, 'playlistPanelVideoRenderer')) ?_queued(row),
  ]) {
    tracks.putIfAbsent(track.id, () => track);
  }
  return tracks.values.toList();
}

/// The official music videos found by a search for videos. Most of what that
/// finds is uploaded by somebody else: lyrics, slowed versions, long mixes.
List<Track> parseOfficialVideos(Json page) => [
  for (final row in _all(page, 'musicResponsiveListItemRenderer'))
    if (_first(row, 'musicVideoType') == _officialVideo)
      ?_listed(row, '', const [], null),
];

/// The playlists found by a search for them.
List<Playlist> parsePlaylists(Json page) => [
  for (final row in _all(page, 'musicResponsiveListItemRenderer'))
    ?_listedPlaylist(row),
];

/// The artists found by a search for them.
List<Artist> parseArtists(Json page) => [
  for (final row in _all(page, 'musicResponsiveListItemRenderer'))
    ?_listedArtist(row),
];

/// The page of the artist called [id], or null if there is none.
ArtistProfile? parseArtistProfile(Json page, String id) {
  final header =
      _all(page, 'musicImmersiveHeaderRenderer').firstOrNull ??
      _all(page, 'musicVisualHeaderRenderer').firstOrNull;
  final name = _text(_at(header, ['title']));
  if (name.isEmpty) return null;
  final audience = _text(_at(header, ['monthlyListenerCount']));
  // The only list that isn't a shelf to scroll sideways.
  final top = _all(page, 'musicShelfRenderer').firstOrNull;
  final topSongs = [
    for (final track in parseTracks(top))
      if (!track.isVideo) track,
  ];
  final all = _string(_first(_at(top, ['title']), 'browseId'));
  return ArtistProfile(
    artist: Artist(
      id: id,
      name: name,
      description: audience.isEmpty
          ? _text(_first(header, 'longSubscriberCountText'))
          : audience,
      artworkUrl: _artwork(_at(header, ['thumbnail'])),
    ),
    topSongs: topSongs,
    topSongsId: topSongs.isEmpty ? null : _playlistId(all),
    shelves: [
      for (final shelf in parseShelves(page))
        if (shelf.playlists.isNotEmpty)
          PlaylistShelf(title: shelf.title, playlists: shelf.playlists),
    ],
    similar: [
      for (final item in _all(page, 'musicTwoRowItemRenderer'))
        ?_shelvedArtist(item),
    ],
  );
}

MusicHeader? parseHeader(Json page) {
  final header = _all(page, 'musicResponsiveHeaderRenderer').firstOrNull;
  final title = _text(_at(header, ['title']));
  if (title.isEmpty) return null;
  final strapline = _at(header, ['straplineTextOne']);
  final artist = _text(strapline);
  return MusicHeader(
    title: title,
    artist: artist,
    artists: _credited(strapline),
    author:
        _string(
          _at(header, ['facepile', 'avatarStackViewModel', 'text', 'content']),
        ) ??
        '',
    description: [
      _text(_at(header, ['subtitle'])),
      if (artist.isNotEmpty) artist,
    ].join(_separator),
    artworkUrl: _artwork(_at(header, ['thumbnail'])),
  );
}

/// What to ask for to get the rest of a long playlist, or null at its end.
String? parseContinuation(Json page) =>
    _string(_first(_all(page, 'continuationItemRenderer').lastOrNull, 'token'));

/// The playlist with an album's songs as audio. The album's own page often
/// lists their videos instead.
String? parseAudioPlaylistId(Json albumPage) => _values(
  albumPage,
  'playlistId',
).whereType<String>().where((id) => id.startsWith('OLAK5uy_')).firstOrNull;

const _separator = ' • ';

/// An artist's own music video.
const _officialVideo = 'MUSIC_VIDEO_TYPE_OMV';

/// Ids become file names and parts of addresses.
final _safeId = RegExp(r'^[\w-]+$');
final _clockTime = RegExp(r'^\d+(:\d\d)+$');

/// A song in a list.
Track? _listed(
  Json row,
  String artist,
  List<Artist> artists,
  String? artworkUrl,
) {
  if (row['musicItemRendererDisplayPolicy'] case final String policy
      when policy.endsWith('GREY_OUT')) {
    return null;
  }
  final columns = _columns(row);
  // "Artist & Artist • Album • 3:28", or just the first of those.
  final credits = columns.elementAtOrNull(1);
  final byline = _text(credits).split(_separator);
  final isCredited = byline.first.isNotEmpty;
  final fixed = _all(
    row['fixedColumns'],
    'musicResponsiveListItemFixedColumnRenderer',
  ).firstOrNull;
  return _track(
    id: _at(row, ['playlistItemData', 'videoId']) ?? _first(row, 'videoId'),
    type: _first(row, 'musicVideoType'),
    title: _text(columns.firstOrNull),
    artist: isCredited ? byline.first : artist,
    artists: isCredited ? _credited(credits) : artists,
    length: _length(_text(fixed?['text'])) ?? _length(byline.last),
    artworkUrl: _artwork(row['thumbnail']) ?? artworkUrl,
  );
}

/// A list row's texts: first its title, then what else there is to say.
List<Object?> _columns(Json row) => [
  for (final column in _all(
    row['flexColumns'],
    'musicResponsiveListItemFlexColumnRenderer',
  ))
    column['text'],
];

/// The artists that [text] links to.
List<Artist> _credited(Object? text) => [
  if (_at(text, ['runs']) case final List<Object?> runs)
    for (final run in runs)
      ?_artistFrom(run, name: _string(_at(run, ['text']))),
];

/// A song in a queue, which is described a little differently.
Track? _queued(Json row) => _track(
  id: row['videoId'],
  type: _first(row, 'musicVideoType'),
  title: _text(row['title']),
  artist: _text(row['longBylineText']).split(_separator).first,
  artists: _credited(row['longBylineText']),
  length: _length(_text(row['lengthText'])),
  artworkUrl: _artwork(row['thumbnail']),
);

Track? _track({
  required Object? id,
  required Object? type,
  required String title,
  required String artist,
  required List<Artist> artists,
  required Duration? length,
  required String? artworkUrl,
}) {
  if (id is! String || !_safeId.hasMatch(id) || title.isEmpty) return null;
  final bool isVideo;
  switch (type) {
    // "Audio track video": the song itself, as its label released it.
    case 'MUSIC_VIDEO_TYPE_ATV':
      isVideo = false;
    // An artist's music video, somebody's upload, or a label's.
    case _officialVideo ||
        'MUSIC_VIDEO_TYPE_UGC' ||
        'MUSIC_VIDEO_TYPE_OFFICIAL_SOURCE_MUSIC':
      isVideo = true;
    default:
      return null;
  }
  return Track(
    id: id,
    title: title,
    artist: artist,
    length: length,
    cover: CoverStyle.forId(id),
    artworkUrl: artworkUrl,
    isVideo: isVideo,
    artists: artists,
  );
}

/// A playlist or album on a shelf.
Playlist? _playlist(Json item) => _playlistFrom(
  item,
  name: _text(item['title']),
  description: _text(item['subtitle']),
  artwork: item['thumbnailRenderer'],
);

/// A playlist or album in a list.
Playlist? _listedPlaylist(Json row) {
  final columns = _columns(row);
  return _playlistFrom(
    row,
    name: _text(columns.firstOrNull),
    description: _text(columns.elementAtOrNull(1)),
    artwork: row['thumbnail'],
  );
}

/// The playlist or album that [item] links to, without its songs.
Playlist? _playlistFrom(
  Json item, {
  required String name,
  required String description,
  required Object? artwork,
}) {
  final page = _string(
    _at(item, ['navigationEndpoint', 'browseEndpoint', 'browseId']),
  );
  if (page == null || name.isEmpty) return null;
  final id = _playlistId(page);
  if (id == null) return null; // An artist or a podcast.
  return Playlist(
    id: id,
    name: name,
    description: description,
    cover: CoverStyle.forId(id),
    artworkUrl: _artwork(artwork),
    source: PlaylistSource.youtubeMusic,
  );
}

/// The id of the playlist or album on [page], if that is what it is.
String? _playlistId(String? page) {
  if (page == null || !_safeId.hasMatch(page)) return null;
  if (page.startsWith('VL')) return page.substring(2);
  return page.startsWith('MPRE') ? page : null;
}

/// An artist in a list, described as "Artist • 72.2M monthly audience".
Artist? _listedArtist(Json row) {
  final columns = _columns(row);
  return _artistFrom(
    row,
    name: _text(columns.firstOrNull),
    description: _text(columns.elementAtOrNull(1)).split(_separator).last,
    artwork: row['thumbnail'],
  );
}

/// An artist on a shelf.
Artist? _shelvedArtist(Json item) => _artistFrom(
  item,
  name: _text(item['title']),
  description: _text(item['subtitle']),
  artwork: item['thumbnailRenderer'],
);

/// The artist that [item] itself links to.
Artist? _artistFrom(
  Object? item, {
  required String? name,
  String description = '',
  Object? artwork,
}) {
  final link = _at(item, ['navigationEndpoint', 'browseEndpoint']);
  final id = _string(_at(link, ['browseId']));
  if (id == null || !_safeId.hasMatch(id)) return null;
  if (_first(link, 'pageType') != 'MUSIC_PAGE_TYPE_ARTIST') return null;
  if (name == null || name.trim().isEmpty) return null;
  return Artist(
    id: id,
    name: name.trim(),
    description: description,
    artworkUrl: _artwork(artwork),
  );
}

Mood? _mood(Json item) {
  final name = _text(item['buttonText']);
  final id = _string(_first(item['clickCommand'], 'params'));
  if (name.isEmpty || id == null) return null;
  return Mood(id: id, name: name, cover: CoverStyle.forId(name));
}

/// The largest picture there is. Lists only offer small ones, but Google's
/// picture servers scale to order. Wide photos come with `-p`, which crops them.
String? _artwork(Object? node) {
  final sizes = _first(node, 'thumbnails');
  if (sizes is! List || sizes.isEmpty) return null;
  return _string(_at(sizes.last, ['url']))?.replaceFirstMapped(
    RegExp(r'=w\d+-h\d+(-p)?.*$'),
    (match) => '=w544-h544${match[1] ?? ''}-l90-rj',
  );
}

Duration? _length(String text) {
  if (!_clockTime.hasMatch(text)) return null;
  final seconds = text
      .split(':')
      .fold(0, (total, part) => total * 60 + int.parse(part));
  return Duration(seconds: seconds);
}

/// Text comes in pieces, one per link or style.
String _text(Object? node) => switch (_at(node, ['runs'])) {
  final List<Object?> runs => [
    for (final run in runs) _string(_at(run, ['text'])) ?? '',
  ].join().trim(),
  _ => '',
};

String? _string(Object? value) => value is String ? value : null;

Object? _at(Object? node, List<String> path) {
  for (final key in path) {
    if (node is! Map) return null;
    node = node[key];
  }
  return node;
}

/// Every value stored under [key], however deep, in order.
Iterable<Object?> _values(Object? node, String key) sync* {
  if (node is Map) {
    for (final entry in node.entries) {
      if (entry.key == key) yield entry.value;
      yield* _values(entry.value, key);
    }
  } else if (node is List) {
    for (final item in node) {
      yield* _values(item, key);
    }
  }
}

Object? _first(Object? node, String key) => _values(node, key).firstOrNull;

Iterable<Json> _all(Object? node, String key) =>
    _values(node, key).whereType<Json>();
