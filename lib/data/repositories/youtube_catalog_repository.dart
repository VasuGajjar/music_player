import '../../domain/models/artist.dart';
import '../../domain/models/artist_profile.dart';
import '../../domain/models/cover_style.dart';
import '../../domain/models/mood.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';
import '../services/youtube_music/innertube_client.dart';
import '../services/youtube_music/music_parser.dart';
import 'catalog_repository.dart';

/// The real YouTube Music, without an account.
class YouTubeCatalogRepository implements CatalogRepository {
  YouTubeCatalogRepository(
    this._music, {
    DateTime Function() now = DateTime.now,
  }) : _home = _Remembered(now),
       _explore = _Remembered(now);

  static const _maxMoods = 8;
  static const _maxPopular = 20;
  static const _maxOnShelf = 20;

  /// Fewer songs than this don't make a "popular" list.
  static const _minPopular = 5;

  /// What is longer is no music video, whatever it is labelled: hour-long loops
  /// are "official" at times.
  static const _maxVideoLength = Duration(minutes: 15);

  static final _betweenArtists = RegExp(', | & ');

  /// Parts of a playlist to ask for, a hundred songs each.
  static const _maxPages = 5;

  final InnerTubeClient _music;
  final _Remembered<List<MusicShelf>> _home;
  final _Remembered<List<MusicShelf>> _explore;

  @override
  Future<List<Mood>> moods() async {
    final moods = [
      for (final shelf in await _explorePage())
        if (shelf.link == 'FEmusic_moods_and_genres') ...shelf.moods,
    ];
    return [
      // They are shown side by side, so no two should look the same.
      for (final (i, mood) in moods.take(_maxMoods).indexed)
        Mood(
          id: mood.id,
          name: mood.name,
          cover: CoverStyle.values[i % CoverStyle.values.length],
        ),
    ];
  }

  @override
  Future<List<PlaylistShelf>> moodPlaylists(Mood mood) async {
    final shelves = await _music.browse(
      'FEmusic_moods_and_genres_category',
      parseShelves,
      params: mood.id,
    );
    return [
      for (final shelf in shelves)
        if (shelf.playlists.isNotEmpty)
          PlaylistShelf(
            title: shelf.title,
            playlists: shelf.playlists.take(_maxOnShelf).toList(),
          ),
    ];
  }

  @override
  Future<List<Playlist>> newReleases() async => [
    for (final shelf in await _explorePage())
      if (shelf.link == 'FEmusic_new_releases_albums') ...shelf.playlists,
  ];

  @override
  Future<List<Playlist>> curatedPlaylists() async => {
    for (final shelf in await _homePage())
      for (final playlist in shelf.playlists) playlist.id: playlist,
  }.values.toList();

  @override
  Future<Playlist?> playlist(String id) async {
    final isAlbum = id.startsWith('MPRE');
    final page = await _music.browse(isAlbum ? id : 'VL$id', _parsePage);
    final header = page.header;
    if (header == null) return null;
    final audio = page.audioPlaylistId;
    final tracks = isAlbum && audio != null
        ? await _songsOf(await _music.browse('VL$audio', _parsePage))
        : await _songsOf(page);
    return Playlist(
      id: id,
      name: header.title,
      // A playlist's own says no more than "Playlist • 2026".
      description: isAlbum
          ? header.description
          : header.author.isEmpty
          ? ''
          : 'by ${header.author}',
      cover: CoverStyle.forId(id),
      artworkUrl: header.artworkUrl,
      source: PlaylistSource.youtubeMusic,
      entries: [
        for (final track in _songsFirst(tracks)) PlaylistEntry(track: track),
      ],
    );
  }

  /// Home has a shelf of popular songs in some countries. Elsewhere, the songs
  /// from the playlists it recommends come closest.
  @override
  Future<List<Track>> popular() async {
    for (final shelf in await _homePage()) {
      final songs = _songsOnly(shelf.tracks);
      if (songs.length >= _minPopular) return songs.take(_maxPopular).toList();
    }
    for (final playlist in (await curatedPlaylists()).take(3)) {
      final page = await _music.browse('VL${playlist.id}', _parsePage);
      final songs = _songsOnly(page.tracks);
      if (songs.length >= _minPopular) return songs.take(_maxPopular).toList();
    }
    return const [];
  }

  @override
  Future<List<Track>> search(String query) async =>
      _songsOnly(await _music.searchSongs(query, parseTracks));

  @override
  Future<List<Track>> searchVideos(String query) async {
    final videos = await _music.searchVideos(query, parseOfficialVideos);
    final listed = <(String, String)>{};
    return [
      for (final video in videos)
        // Live streams have no length.
        if (video.length case final length? when length <= _maxVideoLength)
          // Artists upload some more than once.
          if (listed.add((video.title, video.artist))) video,
    ];
  }

  @override
  Future<List<PlaylistShelf>> searchPlaylists(String query) async {
    final (own, listeners) = await (
      _music.searchPlaylists(query, parsePlaylists, byListeners: false),
      _music.searchPlaylists(query, parsePlaylists, byListeners: true),
    ).wait;
    return [
      if (own.isNotEmpty)
        PlaylistShelf(title: 'By YouTube Music', playlists: own),
      if (listeners.isNotEmpty)
        PlaylistShelf(title: 'By listeners', playlists: listeners),
    ];
  }

  @override
  Future<List<Artist>> searchArtists(String query) =>
      _music.searchArtists(query, parseArtists);

  @override
  Future<ArtistProfile?> artist(String id) =>
      _music.browse(id, _profileParser(id));

  /// Songs know their artists, except those saved before they did. Those are
  /// found by name, and only by the exact name: better nobody than the wrong
  /// artist.
  @override
  Future<List<Artist>> artistsOf(Track track) async {
    if (track.artists.isNotEmpty) return track.artists;
    if (track.artist.trim().isEmpty) return const [];
    final found = await searchArtists(track.artist);
    Artist? named(String name) => found
        .where((a) => a.name.toLowerCase() == name.trim().toLowerCase())
        .firstOrNull;
    // The whole line first: "Simon & Garfunkel" is one artist.
    if (named(track.artist) case final artist?) return [artist];
    return [
      for (final name in track.artist.split(_betweenArtists)) ?named(name),
    ];
  }

  @override
  Future<List<Track>> suggestions({Track? seed}) async {
    // Starting from a video leads to nothing but videos.
    if (seed == null || seed.isVideo) return popular();
    final songs = _songsOnly(await _music.radio(seed.id, parseTracks))
      ..removeWhere((song) => song.id == seed.id);
    return songs.isEmpty ? popular() : songs;
  }

  Future<List<MusicShelf>> _homePage() =>
      _home.get(() => _music.browse('FEmusic_home', parseShelves));

  Future<List<MusicShelf>> _explorePage() =>
      _explore.get(() => _music.browse('FEmusic_explore', parseShelves));

  /// The songs on [page] and the pages after it.
  Future<List<Track>> _songsOf(_Page page) async {
    final tracks = {for (final track in page.tracks) track.id: track};
    var next = page.continuation;
    for (var pages = 1; next != null && pages < _maxPages; pages++) {
      final more = await _music.browseMore(next, _parsePage);
      for (final track in more.tracks) {
        tracks.putIfAbsent(track.id, () => track);
      }
      next = more.continuation;
    }
    return tracks.values.toList();
  }

  static List<Track> _songsOnly(List<Track> tracks) => [
    for (final track in tracks)
      if (!track.isVideo) track,
  ];

  static List<Track> _songsFirst(List<Track> tracks) => [
    ..._songsOnly(tracks),
    for (final track in tracks)
      if (track.isVideo) track,
  ];
}

/// What there is to know from a playlist's or album's page.
typedef _Page = ({
  MusicHeader? header,
  List<Track> tracks,
  String? continuation,
  String? audioPlaylistId,
});

/// Made out here, so that nothing but [id] goes along to the other isolate.
ArtistProfile? Function(Json) _profileParser(String id) =>
    (page) => parseArtistProfile(page, id);

_Page _parsePage(Json page) {
  final header = parseHeader(page);
  return (
    header: header,
    tracks: parseTracks(
      page,
      artist: header?.artist ?? '',
      artists: header?.artists ?? const [],
      artworkUrl: header?.artworkUrl,
    ),
    continuation: parseContinuation(page),
    audioPlaylistId: parseAudioPlaylistId(page),
  );
}

/// Keeps an answer for a while, so moving between tabs doesn't ask again.
class _Remembered<T> {
  _Remembered(this._now);

  static const _keepFor = Duration(minutes: 30);

  final DateTime Function() _now;
  Future<T>? _answer;
  DateTime? _askedAt;

  Future<T> get(Future<T> Function() ask) {
    final askedAt = _askedAt;
    if (_answer case final answer?
        when askedAt != null && _now().difference(askedAt) < _keepFor) {
      return answer;
    }
    final answer = _answer = ask();
    _askedAt = _now();
    answer.then<void>(
      (_) {},
      onError: (Object _) {
        // Ask again next time.
        if (identical(_answer, answer)) _answer = null;
      },
    );
    return answer;
  }
}
