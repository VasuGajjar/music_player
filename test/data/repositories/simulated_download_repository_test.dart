import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/repositories/simulated_download_repository.dart';
import 'package:music_player/domain/models/download.dart';

import '../../helpers/tracks.dart';

void main() {
  late InMemorySettingsRepository settings;

  /// Runs [body] inside testWidgets' fake clock, so seconds pass instantly.
  void clockTest(
    String name,
    Future<void> Function(WidgetTester, SimulatedDownloadRepository) body, {
    List<Download> seed = const [],
  }) {
    testWidgets(name, (tester) async {
      settings = InMemorySettingsRepository();
      final downloads = SimulatedDownloadRepository(settings, seed: seed);
      await body(tester, downloads);
      downloads.dispose();
      settings.dispose();
    });
  }

  clockTest('saving climbs to 100% and stops', (tester, downloads) async {
    await downloads.save([track('a')]);
    final seen = <int>[downloads.current['a']!.percent];
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
      seen.add(downloads.current['a']!.percent);
    }

    expect(seen, [10, 35, 60, 85, 100, 100]);
    expect(downloads.current['a']!.isComplete, isTrue);
  });

  clockTest('going offline holds progress until back online', (
    tester,
    downloads,
  ) async {
    await downloads.save([track('a')]);
    await tester.pump(const Duration(seconds: 1));

    await settings.setOffline(true);
    await tester.pump(const Duration(seconds: 10));
    expect(downloads.current['a']!.percent, 35);

    await settings.setOffline(false);
    await tester.pump(const Duration(seconds: 1));
    expect(downloads.current['a']!.percent, 60);
  });

  clockTest(
    'saving again leaves finished songs alone',
    (tester, downloads) async {
      await downloads.save([track('a'), track('b')]);

      expect(downloads.current['a']!.percent, 100);
      expect(downloads.current['b']!.percent, 10);
    },
    seed: [Download(track: track('a'), percent: 100)],
  );

  clockTest(
    'an unfinished seeded download carries on',
    (tester, downloads) async {
      await tester.pump(const Duration(seconds: 2));

      expect(downloads.current['a']!.percent, 100);
    },
    seed: [Download(track: track('a'), percent: 60)],
  );

  clockTest('removing mid-save cancels it', (tester, downloads) async {
    await downloads.save([track('a')]);
    await downloads.remove('a');
    await tester.pump(const Duration(seconds: 5));

    expect(downloads.current, isEmpty);
  });
}
