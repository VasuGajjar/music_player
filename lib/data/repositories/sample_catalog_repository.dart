import '../../domain/models/artist.dart';
import '../../domain/models/artist_profile.dart';
import '../../domain/models/cover_style.dart';
import '../../domain/models/mood.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';
import '../services/sample_catalog.dart';
import 'catalog_repository.dart';

class SampleCatalogRepository implements CatalogRepository {
  const SampleCatalogRepository();

  @override
  Future<List<Mood>> moods() async => SampleCatalog.moods;

  @override
  Future<List<PlaylistShelf>> moodPlaylists(Mood mood) async => const [
    PlaylistShelf(
      title: 'Made for this',
      playlists: SampleCatalog.curatedPlaylists,
    ),
  ];

  @override
  Future<List<Playlist>> newReleases() async => SampleCatalog.newReleases;

  @override
  Future<List<Playlist>> curatedPlaylists() async =>
      SampleCatalog.curatedPlaylists;

  @override
  Future<Playlist?> playlist(String id) async => [
    ...SampleCatalog.curatedPlaylists,
    ...SampleCatalog.newReleases,
    for (final artist in SampleCatalog.artists) _allTopSongs(artist),
  ].where((p) => p.id == id).firstOrNull;

  @override
  Future<List<Track>> popular() async => SampleCatalog.popular;

  @override
  Future<List<Track>> search(String query) async => [
    for (final track in SampleCatalog.tracks)
      if (track.matches(query)) track,
  ];

  @override
  Future<List<Track>> searchVideos(String query) async => [
    for (final video in SampleCatalog.videos)
      if (video.matches(query)) video,
  ];

  @override
  Future<List<PlaylistShelf>> searchPlaylists(String query) async {
    final matches = [
      for (final playlist in SampleCatalog.curatedPlaylists)
        if (playlist.name.toLowerCase().contains(query.trim().toLowerCase()))
          playlist,
    ];
    return [
      if (matches.isNotEmpty)
        PlaylistShelf(title: 'By YouTube Music', playlists: matches),
    ];
  }

  @override
  Future<List<Artist>> searchArtists(String query) async => [
    for (final artist in SampleCatalog.artists)
      if (artist.name.toLowerCase().contains(query.trim().toLowerCase()))
        artist,
  ];

  @override
  Future<ArtistProfile?> artist(String id) async {
    final artist = SampleCatalog.artists.where((a) => a.id == id).firstOrNull;
    if (artist == null) return null;
    final all = _allTopSongs(artist);
    bool isTheirs(Track track) => track.artist == artist.name;
    final releases = [
      for (final release in SampleCatalog.newReleases)
        if (release.tracks.any(isTheirs)) release,
    ];
    final playlists = [
      for (final playlist in SampleCatalog.curatedPlaylists)
        if (playlist.tracks.any(isTheirs)) playlist,
    ];
    return ArtistProfile(
      artist: artist,
      topSongs: all.tracks.take(1).toList(),
      topSongsId: all.id,
      shelves: [
        if (releases.isNotEmpty)
          PlaylistShelf(title: 'Singles & EPs', playlists: releases),
        if (playlists.isNotEmpty)
          PlaylistShelf(title: 'Featured on', playlists: playlists),
      ],
      similar: [
        for (final other in SampleCatalog.artists)
          if (other != artist) other,
      ],
    );
  }

  @override
  Future<List<Artist>> artistsOf(Track track) async => [
    if (track.artists.isNotEmpty)
      ...track.artists
    else
      for (final artist in SampleCatalog.artists)
        if (artist.name == track.artist) artist,
  ];

  @override
  Future<List<Track>> suggestions({Track? seed}) async => SampleCatalog.tracks;

  static Playlist _allTopSongs(Artist artist) => Playlist(
    id: 'top-${artist.id}',
    name: 'Top songs',
    description: 'by ${artist.name}',
    cover: CoverStyle.forId(artist.id),
    source: PlaylistSource.youtubeMusic,
    entries: [
      for (final track in SampleCatalog.tracks)
        if (track.artist == artist.name) PlaylistEntry(track: track),
    ],
  );
}
