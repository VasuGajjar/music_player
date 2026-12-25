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
  ].where((p) => p.id == id).firstOrNull;

  @override
  Future<List<Track>> popular() async => SampleCatalog.popular;

  @override
  Future<List<Track>> search(String query) async => [
    for (final track in SampleCatalog.tracks)
      if (track.matches(query)) track,
  ];

  @override
  Future<List<Track>> suggestions({Track? seed}) async => SampleCatalog.tracks;
}
