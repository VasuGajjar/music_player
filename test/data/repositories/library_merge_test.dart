import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/library_merge.dart';
import 'package:music_player/domain/models/library.dart';

import '../../helpers/playlists.dart';

List<String> _ids(Library library) => [for (final p in library.own) p.id];

void main() {
  group('Meeting for the first time', () {
    test('both sides are kept', () {
      final merged = mergeLibraries(
        base: null,
        mine: Library(
          own: [playlist('mine')],
          added: [playlist('yt-mine', own: false)],
          likedTrackIds: const {'a', 'b'},
        ),
        theirs: Library(
          own: [playlist('theirs')],
          added: [playlist('yt-theirs', own: false)],
          likedTrackIds: const {'b', 'c'},
        ),
      );

      expect(_ids(merged), ['mine', 'theirs']);
      expect([for (final p in merged.added) p.id], ['yt-theirs', 'yt-mine']);
      expect(merged.likedTrackIds, {'a', 'b', 'c'});
    });

    test('two playlists that only share an id both stay', () {
      final merged = mergeLibraries(
        base: null,
        mine: Library(
          own: [
            playlist('road-trip', name: 'Road trip', songs: ['a']),
            playlist('road-trip-2', name: 'Road trip', songs: ['c']),
          ],
        ),
        theirs: Library(
          own: [
            playlist('road-trip', name: 'Road trip', songs: ['b']),
          ],
        ),
      );

      expect(_ids(merged), ['road-trip-3', 'road-trip-2', 'road-trip']);
      expect([for (final p in merged.own) p.name], List.filled(3, 'Road trip'));
      expect(merged.own.map(songsOf), [
        ['a'],
        ['c'],
        ['b'],
      ]);
    });

    test('the same playlist on both sides stays one', () {
      final library = Library(
        own: [
          playlist('mix', songs: ['a', 'b']),
        ],
        added: [playlist('yt', own: false)],
      );
      expect(
        mergeLibraries(base: null, mine: library, theirs: library),
        library,
      );
    });
  });

  group('Since the last sync', () {
    final base = Library(
      own: [
        playlist('a', songs: ['1', '2', '3']),
        playlist('b', songs: ['1']),
      ],
      added: [playlist('yt', own: false)],
      likedTrackIds: const {'x', 'y'},
    );

    Library change(
      Library Function(Library) mine, [
      Library Function(Library)? theirs,
    ]) => mergeLibraries(
      base: base,
      mine: mine(base),
      theirs: theirs == null ? base : theirs(base),
    );

    test('a change on either side alone wins', () {
      Library edit(Library library) => Library(
        own: [
          playlist('new'),
          playlist('a', name: 'Renamed', songs: ['1', '3', '4']),
        ],
        likedTrackIds: const {'y', 'z'},
      );
      expect(change(edit), edit(base));
      expect(change((library) => library, edit), edit(base));
      expect(change((library) => library), base);
    });

    test('songs added and removed on both sides all count', () {
      final merged = change(
        (library) => library.copyWith(
          own: [
            playlist('a', songs: ['1', '2', 'mine']),
          ],
        ),
        (library) => library.copyWith(
          own: [
            playlist('a', name: 'Renamed', songs: ['2', '3', 'theirs']),
          ],
        ),
      );
      expect(merged.own.single.name, 'Renamed');
      expect(songsOf(merged.own.single), ['2', 'theirs', 'mine']);
    });

    test('renamed on both sides, this side wins', () {
      final merged = change(
        (library) => library.copyWith(own: [playlist('b', name: 'Mine')]),
        (library) => library.copyWith(own: [playlist('b', name: 'Theirs')]),
      );
      expect(merged.own.single.name, 'Mine');
    });

    test('a playlist deleted here but changed there stays', () {
      final changed = playlist('a', songs: ['1', '2', '3', '4']);
      final merged = change(
        (library) => library.copyWith(own: []),
        (library) => library.copyWith(own: [changed]),
      );
      expect(merged.own, [changed]);
    });

    test('a playlist changed here but deleted there stays', () {
      final changed = playlist('a', songs: ['1', '2', '3', '4']);
      final merged = change(
        (library) => library.copyWith(own: [changed]),
        (library) => library.copyWith(own: []),
      );
      expect(merged.own, [changed]);
    });

    test('what is new here keeps its place in the list', () {
      final merged = change(
        (library) => library.copyWith(
          own: [
            playlist('top'),
            library.own[0],
            playlist('middle-1'),
            playlist('middle-2'),
            library.own[1],
            playlist('bottom'),
          ],
        ),
        (library) => library.copyWith(own: [playlist('there'), ...library.own]),
      );
      expect(_ids(merged), [
        'there',
        'top',
        'a',
        'middle-1',
        'middle-2',
        'b',
        'bottom',
      ]);
    });

    test('likes given and taken back on both sides all count', () {
      final merged = change(
        (library) => library.copyWith(likedTrackIds: {'y', 'mine'}),
        (library) => library.copyWith(likedTrackIds: {'x', 'y', 'theirs'}),
      );
      expect(merged.likedTrackIds, {'y', 'mine', 'theirs'});
    });

    test('a new playlist that made it there already is not doubled', () {
      // As when the answer to a save got lost, and a song was added since.
      final merged = change(
        (library) => library.copyWith(
          own: [
            playlist('new', songs: ['1', '2']),
            ...library.own,
          ],
        ),
        (library) => library.copyWith(
          own: [
            playlist('new', songs: ['1']),
            ...library.own,
          ],
        ),
      );
      expect(_ids(merged), ['new', 'a', 'b']);
      expect(songsOf(merged.own.first), ['1', '2']);
    });
  });
}
