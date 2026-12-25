import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_history_repository.dart';

import '../../helpers/tracks.dart';

void main() {
  test('lists the latest song first, and each song once', () {
    final history = InMemoryHistoryRepository([track('a'), track('b')]);
    addTearDown(history.dispose);
    history
      ..add(track('c'))
      ..add(track('b'));

    expect(history.current.map((t) => t.id), ['b', 'c', 'a']);
  });

  test('forgets songs after the fiftieth', () {
    final history = InMemoryHistoryRepository();
    addTearDown(history.dispose);
    for (var i = 0; i < 60; i++) {
      history.add(track('$i'));
    }

    expect(history.current, hasLength(50));
    expect(history.current.last.id, '10');
  });
}
