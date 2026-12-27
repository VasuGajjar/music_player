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

  group('Playlists', () {
    testWidgets('lists playlists that match instead of songs', (tester) async {
      await pumpApp(tester, location: '/search');
      expect(find.text('Playlists'), findsNothing);
      await _type(tester, 'slow');
      expect(find.text('Slow Ferry'), findsOneWidget);
      expect(find.text('Slow mornings'), findsNothing);

      await tester.tap(find.text('Playlists'));
      await tester.pumpAndSettle();
      expect(find.text('By YouTube Music'), findsOneWidget);
      expect(find.text('Slow mornings'), findsOneWidget);
      expect(find.text('Slow Ferry'), findsNothing);

      await tester.tap(find.text('Songs'));
      await tester.pumpAndSettle();
      expect(find.text('Slow Ferry'), findsOneWidget);
    });

    testWidgets('stays picked while you type on', (tester) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'slow');
      await tester.tap(find.text('Playlists'));
      await _type(tester, 'late');

      expect(find.text('Late night indie'), findsOneWidget);
      expect(find.text('Slow mornings'), findsNothing);
    });

    testWidgets('opens a playlist, and Back returns to the results', (
      tester,
    ) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'slow');
      await tester.tap(find.text('Playlists'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Slow mornings'));
      await tester.pumpAndSettle();
      expect(find.text('3 songs, by YouTube Music'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('By YouTube Music'), findsOneWidget);
      expect(find.text('Slow mornings'), findsOneWidget);
    });

    testWidgets('no match says what to try', (tester) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'zzz');
      await tester.tap(find.text('Playlists'));
      await tester.pumpAndSettle();

      expect(
        find.text('No playlists match. Try another spelling, or fewer words.'),
        findsOneWidget,
      );
    });

    testWidgets('a late answer about songs is ignored', (tester) async {
      final catalog = _SlowCatalog();
      await pumpApp(tester, location: '/search', catalog: catalog);
      await tester.enterText(find.byType(TextField), 'slow');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Playlists'));
      await tester.pumpAndSettle();
      catalog.pending['slow']!.complete([SampleCatalog.slowFerry]);
      await tester.pumpAndSettle();

      expect(find.text('Slow mornings'), findsOneWidget);
      expect(find.text('Slow Ferry'), findsNothing);
    });

    testWidgets('going offline falls back to saved songs', (tester) async {
      final app = await pumpApp(tester, location: '/search');
      await _type(tester, 'long');
      await tester.tap(find.text('Playlists'));
      await tester.pumpAndSettle();
      await app.settings.setOffline(true);
      await tester.pumpAndSettle();

      expect(find.text('Playlists'), findsNothing);
      expect(find.text('Long Way Round'), findsOneWidget);
    });
  });

  group('Artists', () {
    testWidgets('lists artists that match instead of songs', (tester) async {
      await pumpApp(tester, location: '/search');
      expect(find.text('Artists'), findsNothing);
      await _type(tester, 'theory');
      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();

      expect(find.text('Kite Theory'), findsOneWidget);
      expect(find.text('640K monthly audience'), findsOneWidget);
      expect(find.text('Slow Ferry'), findsNothing);
    });

    testWidgets('opens a profile, and Back returns to the results', (
      tester,
    ) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'm');
      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mira Vale'));
      await tester.pumpAndSettle();
      expect(find.text('Top songs'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Top songs'), findsNothing);
      expect(find.text('Mira Vale'), findsOneWidget);
      expect(find.text('Ines Moreau'), findsWidgets);
    });

    testWidgets('no match says what to try', (tester) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'zzz');
      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();

      expect(
        find.text('No artists match. Try another spelling.'),
        findsOneWidget,
      );
    });

    testWidgets('going offline falls back to saved songs', (tester) async {
      final app = await pumpApp(tester, location: '/search');
      await _type(tester, 'kite');
      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();
      await app.settings.setOffline(true);
      await tester.pumpAndSettle();

      expect(find.text('Artists'), findsNothing);
      expect(find.text('Long Way Round'), findsOneWidget);
    });

    testWidgets('fits a small phone with text at 200%', (tester) async {
      await pumpApp(
        tester,
        location: '/search',
        size: smallPhone,
        textScale: 2,
      );
      await _type(tester, 'm');
      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('Videos', () {
    testWidgets('lists official videos, which a search for songs leaves out', (
      tester,
    ) async {
      await pumpApp(tester, location: '/search');
      expect(find.text('Videos'), findsNothing);
      await _type(tester, 'lanterns');
      expect(find.text('Paper Lanterns'), findsOneWidget);
      expect(find.text('Paper Lanterns (Official Video)'), findsNothing);

      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();
      expect(find.text('Paper Lanterns (Official Video)'), findsOneWidget);
      expect(find.text('Paper Lanterns'), findsNothing);

      await tester.tap(find.text('Songs'));
      await tester.pumpAndSettle();
      expect(find.text('Paper Lanterns'), findsOneWidget);
    });

    testWidgets('stays picked while you type on', (tester) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'lanterns');
      await tester.tap(find.text('Videos'));
      await _type(tester, 'roof');

      expect(find.text('Tin Roof'), findsOneWidget);
    });

    testWidgets('plays the one you tap', (tester) async {
      final app = await pumpApp(tester, location: '/search');
      await _type(tester, 'roof');
      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tin Roof'));
      await tester.pump();

      expect(app.playback.current.track?.id, 'tin-roof');
      expect(app.playback.current.track?.isVideo, isTrue);
    });

    testWidgets('no match says what to try', (tester) async {
      await pumpApp(tester, location: '/search');
      await _type(tester, 'zzz');
      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "No official videos match. Try the song's name with the artist's.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('a late answer about songs is ignored', (tester) async {
      final catalog = _SlowCatalog();
      await pumpApp(tester, location: '/search', catalog: catalog);
      await tester.enterText(find.byType(TextField), 'roof');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();
      catalog.pending['roof']!.complete([SampleCatalog.slowFerry]);
      await tester.pumpAndSettle();

      expect(find.text('Tin Roof'), findsOneWidget);
      expect(find.text('Slow Ferry'), findsNothing);
    });

    testWidgets('going offline falls back to saved songs', (tester) async {
      final app = await pumpApp(tester, location: '/search');
      await _type(tester, 'long');
      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();
      await app.settings.setOffline(true);
      await tester.pumpAndSettle();

      expect(find.text('Videos'), findsNothing);
      expect(find.text('Long Way Round'), findsOneWidget);
    });

    testWidgets('fits a small phone with text at 200%', (tester) async {
      await pumpApp(
        tester,
        location: '/search',
        size: smallPhone,
        textScale: 2,
      );
      await _type(tester, 'lanterns');
      await tester.ensureVisible(find.text('Videos'));
      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Paper Lanterns (Official Video)'), findsOneWidget);
    });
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
