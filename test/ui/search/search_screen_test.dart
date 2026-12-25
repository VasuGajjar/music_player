import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/services/sample_catalog.dart';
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

  testWidgets('a mood fills the field and finds its songs', (tester) async {
    await pumpApp(tester, location: '/search');
    await tester.tap(find.text('Rain'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Rain',
    );
    expect(find.text('Songs'), findsOneWidget);
    expect(find.text('Monsoon Radio'), findsOneWidget);
    expect(find.text('Low Sun'), findsNothing);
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

  testWidgets('no match suggests an artist', (tester) async {
    await pumpApp(tester, location: '/search');
    await _type(tester, 'zzz');

    expect(
      find.text('No songs match. Try an artist, like Mira Vale.'),
      findsOneWidget,
    );
  });

  testWidgets('a late answer to an older query is ignored', (tester) async {
    final catalog = _SlowCatalog();
    await pumpApp(tester, location: '/search', catalog: catalog);
    await tester.enterText(find.byType(TextField), 'low');
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'ferry');
    await tester.pump();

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
