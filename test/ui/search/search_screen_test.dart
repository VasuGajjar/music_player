import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/mood.dart';
import 'package:music_player/domain/models/track.dart';

import '../../helpers/pump_app.dart';

/// Answers each search only when the test says so.
class _SlowCatalog extends SampleCatalogRepository {
  final pending = <String, Completer<List<Track>>>{};

  @override
  Future<List<Track>> search(String query) =>
      (pending[query] = Completer()).future;
}

class _FlakyCatalog extends SampleCatalogRepository {
  bool online = false;

  @override
  Future<List<Track>> search(String query) async =>
      online ? super.search(query) : throw Exception('no signal');
}

class _NoMoods extends SampleCatalogRepository {
  @override
  Future<List<Mood>> moods() async => throw Exception('no signal');
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts with moods and popular songs', (tester) async {
    await pumpApp(tester, location: '/search');

    expect(find.text('Night drive'), findsOneWidget);
    expect(find.text('Popular right now'), findsOneWidget);
    expect(find.text('Low Sun'), findsOneWidget);
  });

  testWidgets('a mood opens its playlists, and Back returns', (tester) async {
    await pumpApp(tester, location: '/search');
    await tester.tap(find.text('Rain'));
    await tester.pumpAndSettle();
    expect(find.text('Rain'), findsOneWidget);
    expect(find.text('Made for this'), findsOneWidget);

    await tester.tap(find.text('Monsoon evenings'));
    await tester.pumpAndSettle();
    expect(find.text('4 songs, by YouTube Music'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Made for this'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Popular right now'), findsOneWidget);
  });

  testWidgets('waits for a pause in the typing before it searches', (
    tester,
  ) async {
    final catalog = _SlowCatalog();
    await pumpApp(tester, location: '/search', catalog: catalog);
    for (final text in ['s', 'sl', 'slo', 'slow']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(catalog.pending, isEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    expect(catalog.pending.keys, ['slow']);
    catalog.pending['slow']!.complete([]);
    await tester.pumpAndSettle();
  });

  testWidgets('works without moods when they fail to load', (tester) async {
    await pumpApp(tester, location: '/search', catalog: _NoMoods());

    expect(find.text('Night drive'), findsNothing);
    expect(find.text('Popular right now'), findsOneWidget);
  });

  testWidgets('Clear brings the moods back', (tester) async {
    await pumpApp(tester, location: '/search');
    await _type(tester, 'kite');
    expect(find.text('Night drive'), findsNothing);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(find.text('Night drive'), findsOneWidget);
    expect(find.text('Clear'), findsNothing);
  });

  testWidgets('no match says what to try', (tester) async {
    await pumpApp(tester, location: '/search');
    await _type(tester, 'zzz');

    expect(
      find.text('No songs match. Try another spelling, or an artist.'),
      findsOneWidget,
    );
  });

  testWidgets('a late answer to an older query is ignored', (tester) async {
    final catalog = _SlowCatalog();
    await pumpApp(tester, location: '/search', catalog: catalog);
    await tester.enterText(find.byType(TextField), 'low');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'ferry');
    await tester.pump(const Duration(milliseconds: 400));

    catalog.pending['ferry']!.complete([SampleCatalog.slowFerry]);
    await tester.pumpAndSettle();
    catalog.pending['low']!.complete([SampleCatalog.lowSun]);
    await tester.pumpAndSettle();

    expect(find.text('Slow Ferry'), findsOneWidget);
    expect(find.text('Low Sun'), findsNothing);
  });

  testWidgets('a failed search can be retried', (tester) async {
    final catalog = _FlakyCatalog();
    await pumpApp(tester, location: '/search', catalog: catalog);
    await _type(tester, 'ferry');
    expect(find.text("Couldn't load music."), findsOneWidget);

    catalog.online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Slow Ferry'), findsOneWidget);
  });

  testWidgets('offline, lists and searches saved songs only', (tester) async {
    await pumpApp(tester, location: '/search', offline: true);
    expect(find.text('Ready to play'), findsOneWidget);
    expect(find.text('Second Storey'), findsOneWidget);

    await _type(tester, 'monsoon');
    expect(
      find.text('No saved songs match. Go online to search everything.'),
      findsOneWidget,
    );
  });
}
