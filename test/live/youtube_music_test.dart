@Tags(['live'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:music_player/data/repositories/youtube_catalog_repository.dart';
import 'package:music_player/data/services/youtube_music/innertube_client.dart';

/// Checks that YouTube Music still answers the way the parser expects. When
/// the app shows nothing but these pass, the fault is in the app.
void main() {
  late http.Client web;
  late YouTubeCatalogRepository catalogue;

  setUpAll(() {
    // Flutter's tests block the network. These are the exception.
    HttpOverrides.global = null;
    web = http.Client();
    catalogue = YouTubeCatalogRepository(InnerTubeClient(web));
  });

  tearDownAll(() => web.close());

  test('search finds songs only', () async {
    for (final query in ['daft punk', 'arijit singh', 'lofi rain']) {
      final songs = await catalogue.search(query);
      expect(songs.length, greaterThan(10), reason: query);
      expect(songs.any((t) => t.isVideo), isFalse, reason: query);
      expect(songs.every((t) => t.artist.isNotEmpty), isTrue, reason: query);
      expect(songs.every((t) => t.length != null), isTrue, reason: query);
      expect(songs.every((t) => t.artworkUrl != null), isTrue, reason: query);
    }
  });

  test('home and explore fill their shelves', () async {
    final (moods, releases, curated, popular) = await (
      catalogue.moods(),
      catalogue.newReleases(),
      catalogue.curatedPlaylists(),
      catalogue.popular(),
    ).wait;
    expect(moods, hasLength(8));
    expect(releases.length, greaterThan(10));
    expect(curated.length, greaterThan(5));
    expect(popular.length, greaterThanOrEqualTo(5));
    expect(popular.any((t) => t.isVideo), isFalse);
  });

  test('playlists list songs, then videos', () async {
    final curated = await catalogue.curatedPlaylists();
    final playlist = (await catalogue.playlist(curated.first.id))!;
    expect(playlist.name, curated.first.name);
    expect(playlist.tracks.length, greaterThan(10));
    final kinds = [for (final t in playlist.tracks) t.isVideo ? 1 : 0];
    expect(kinds, [...kinds]..sort());
  });

  test('albums list songs, not videos', () async {
    final releases = await catalogue.newReleases();
    final albums = await Future.wait([
      for (final release in releases.take(5)) catalogue.playlist(release.id),
    ]);
    for (final album in albums) {
      expect(album!.tracks, isNotEmpty, reason: album.name);
      expect(album.tracks.any((t) => t.isVideo), isFalse, reason: album.name);
    }
  });

  test('moods lead to playlists', () async {
    final moods = await catalogue.moods();
    final shelves = await catalogue.moodPlaylists(moods.first);
    expect(shelves, isNotEmpty);
    expect(shelves.first.title, isNotEmpty);
  });

  test('a song leads to similar songs', () async {
    final seed = (await catalogue.search('daft punk')).first;
    final songs = await catalogue.suggestions(seed: seed);
    expect(songs.length, greaterThan(10));
    expect(songs.any((t) => t.isVideo || t.id == seed.id), isFalse);
  });

  test('a playlist that does not exist is null, not a failure', () async {
    expect(
      await catalogue.playlist('RDCLAK5uy_doesnotexist000000000000000'),
      isNull,
    );
  });
}
