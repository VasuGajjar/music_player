import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/sample_catalog_repository.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/artist.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/playback_state.dart';
import 'package:music_player/domain/models/track.dart';

import '../../helpers/pump_app.dart';

const _duet = Track(
  id: 'duet',
  title: 'Duet',
  artist: 'Mira Vale & Halden',
  cover: CoverStyle.bus,
  artists: [
    Artist(id: 'mira-vale', name: 'Mira Vale'),
    Artist(id: 'halden', name: 'Halden'),
  ],
);

const _unknown = Track(
  id: 'unknown',
  title: 'Unknown',
  artist: 'Various Artists',
  cover: CoverStyle.bus,
);

class _NoSignal extends SampleCatalogRepository {
  const _NoSignal();

  @override
  Future<List<Artist>> artistsOf(Track track) async =>
      throw Exception('no signal');
}

/// Finds a song's artist only when the test says so.
class _SlowCatalog extends SampleCatalogRepository {
  final gate = Completer<void>();
  int asked = 0;

  @override
  Future<List<Artist>> artistsOf(Track track) async {
    asked++;
    await gate.future;
    return super.artistsOf(track);
  }
}

/// Opens the player over [location], as a tap on the mini player does.
Future<void> _openPlayer(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(RegExp('Open player')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens the profile on the tab under the player', (tester) async {
    await pumpApp(tester, location: '/search');
    await _openPlayer(tester);
    await tester.tap(find.text('Ines Moreau').last);
    await tester.pumpAndSettle();

    expect(find.text('310K monthly audience'), findsOneWidget);
    expect(find.byTooltip('Close player'), findsNothing);
    // The song plays on in the mini player.
    expect(find.bySemanticsLabel(RegExp('Open player')), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Popular right now'), findsOneWidget);
  });

  for (final (location, sign) in [
    ('/home', 'New on YouTube Music'),
    ('/library', 'Late drive'),
    ('/search/mood/rain?name=Rain', 'Made for this'),
    ('/library/playlist/late-drive', 'Add songs'),
  ]) {
    testWidgets('Back leads to $location again', (tester) async {
      await pumpApp(tester, location: location);
      await _openPlayer(tester);
      await tester.tap(find.text('Ines Moreau').last);
      await tester.pumpAndSettle();
      expect(find.text('310K monthly audience'), findsOneWidget);

      await tester.tap(find.byTooltip('Back').last);
      await tester.pumpAndSettle();
      expect(find.text('310K monthly audience'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              (w is Text && w.data == sign) ||
              (w is Tooltip && w.message == sign),
        ),
        findsWidgets,
      );
    });
  }

  testWidgets('works when the app started in the player', (tester) async {
    await pumpApp(tester, location: '/player');
    await tester.tap(find.text('Ines Moreau'));
    await tester.pumpAndSettle();
    expect(find.text('310K monthly audience'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('New on YouTube Music'), findsOneWidget);
  });

  testWidgets('from the profile and back does not open it twice', (
    tester,
  ) async {
    await pumpApp(tester, location: '/search');
    for (var i = 0; i < 2; i++) {
      await _openPlayer(tester);
      await tester.tap(find.text('Ines Moreau').last);
      await tester.pumpAndSettle();
      expect(find.text('310K monthly audience'), findsOneWidget);
    }

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Popular right now'), findsOneWidget);
  });

  testWidgets('asks which artist when there are several', (tester) async {
    await pumpApp(
      tester,
      location: '/player',
      playback: const PlaybackState(track: _duet, queue: [_duet]),
    );
    await tester.tap(find.text('Mira Vale & Halden'));
    await tester.pumpAndSettle();
    expect(find.text('Which artist?'), findsOneWidget);

    await tester.tap(find.text('Halden'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('18.4K monthly audience'), findsOneWidget);
  });

  testWidgets('choosing none of several stays in the player', (tester) async {
    await pumpApp(
      tester,
      location: '/player',
      playback: const PlaybackState(track: _duet, queue: [_duet]),
    );
    await tester.tap(find.text('Mira Vale & Halden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Close player'), findsOneWidget);
  });

  testWidgets('says when nobody goes by that name', (tester) async {
    await pumpApp(
      tester,
      location: '/player',
      playback: const PlaybackState(track: _unknown, queue: [_unknown]),
    );
    await tester.tap(find.text('Various Artists'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't find a page for Various Artists."), findsOne);
    expect(find.byTooltip('Close player'), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('says when it could not ask', (tester) async {
    await pumpApp(tester, location: '/player', catalog: const _NoSignal());
    await tester.tap(find.text('Ines Moreau'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't open Ines Moreau. Try again."), findsOneWidget);
    expect(find.byTooltip('Close player'), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('offline, says why it cannot', (tester) async {
    await pumpApp(
      tester,
      location: '/player',
      offline: true,
      playback: const PlaybackState(track: SampleCatalog.nightBus42),
    );
    await tester.tap(find.text('Paper Motel'));
    await tester.pumpAndSettle();

    expect(find.text('Go online to see artists.'), findsOneWidget);
    expect(find.byTooltip('Close player'), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('tapping again while it is looking opens one profile', (
    tester,
  ) async {
    final catalog = _SlowCatalog();
    await pumpApp(tester, location: '/search', catalog: catalog);
    await _openPlayer(tester);
    await tester.tap(find.text('Ines Moreau').last);
    await tester.pump();
    await tester.tap(find.text('Ines Moreau').last, warnIfMissed: false);
    await tester.pump();
    expect(catalog.asked, 1);

    catalog.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('310K monthly audience'), findsOneWidget);
  });

  testWidgets('leaving the player calls the search off', (tester) async {
    final catalog = _SlowCatalog();
    await pumpApp(tester, location: '/search', catalog: catalog);
    await _openPlayer(tester);
    await tester.tap(find.text('Ines Moreau').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Close player'));
    await tester.pumpAndSettle();
    catalog.gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('Popular right now'), findsOneWidget);
    expect(find.text('310K monthly audience'), findsNothing);
  });

  testWidgets('is easy to hit, and said to be a button', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, location: '/player');
    final node = tester.getSemantics(find.text('Ines Moreau'));

    expect(
      node,
      isSemantics(label: 'Ines Moreau', isButton: true, hasTapAction: true),
    );
    expect(node.rect.height, greaterThanOrEqualTo(40));
    semantics.dispose();
  });
}
