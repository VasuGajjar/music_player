import '../../domain/models/mood.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';
import '../services/sample_catalog.dart';
import 'catalog_repository.dart';

class SampleCatalogRepository implements CatalogRepository {
  const SampleCatalogRepository();

  @override
  List<Mood> get moods => SampleCatalog.moods;

  @override
  Future<List<Track>> newReleases() async => SampleCatalog.newReleases;

  @override
  Future<List<Track>> recentlyPlayed() async => SampleCatalog.recentlyPlayed;

  @override
  Future<List<Track>> popular() async => SampleCatalog.popular;

  @override
  Future<List<Track>> search(String query) async => [
    for (final track in SampleCatalog.tracks)
      if (track.matches(query)) track,
  ];

  @override
  Future<List<Track>> suggestions() async => SampleCatalog.tracks;

  @override
  Future<List<Playlist>> curatedPlaylists() async =>
      SampleCatalog.curatedPlaylists;
}
