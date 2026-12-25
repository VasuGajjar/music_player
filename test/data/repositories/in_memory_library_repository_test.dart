import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/in_memory_library_repository.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/playlist.dart';

import '../../helpers/tracks.dart';

const _curated = Playlist(
  id: 'yt-slow',
  name: 'Slow mornings',
  cover: CoverStyle.ferry,
  source: PlaylistSource.youtubeMusic,
);

void main() {
  late InMemoryLibraryRepository library;

  setUp(() => library = InMemoryLibraryRepository());
  tearDown(() => library.dispose());

  Future<Playlist> create(String name) =>
      library.createPlaylist(name: name, friendsCanAdd: true);

  test('a new playlist is listed first', () async {
    await create('Older');
    await create('Newer');

    expect([for (final p in library.current.own) p.name], ['Newer', 'Older']);
  });

  test('a blank name becomes "New playlist"', () async {
    expect((await create('   ')).name, 'New playlist');
  });

  test('ids are slugs, and stay unique when names repeat', () async {
    expect((await create('Road Trip, 2026!')).id, 'road-trip-2026');
    expect((await create('Mix')).id, 'mix');
    expect((await create('Mix')).id, 'mix-2');
  });

  test('a name with no Latin letters still gets a usable id', () async {
    expect((await create('ગીતો')).id, 'playlist');
    expect((await create('🎧🎧')).id, 'playlist-2');
  });

  test('songs you add are credited to you', () async {
    final playlist = await create('Mix');
    await library.addTrack(playlist.id, track('a'));

    expect(library.current.own.single.entries, [
      PlaylistEntry(track: track('a'), addedBy: 'you'),
    ]);
  });

  test('adding the same song twice keeps one', () async {
    final playlist = await create('Mix');
    await library.addTrack(playlist.id, track('a'));
    await library.addTrack(playlist.id, track('a'));

    expect(library.current.own.single.entries, hasLength(1));
  });

  test('the same friend joining twice is listed once', () async {
    final playlist = await create('Mix');
    const riya = Member(name: 'Riya', kind: MemberKind.guest);
    await library.addMember(playlist.id, riya);
    await library.addMember(playlist.id, riya);

    expect(library.current.own.single.members, [riya]);
  });

  test('sharing options belong to one playlist', () async {
    final a = await create('A');
    await create('B');
    await library.updateSharing(
      a.id,
      friendsCanAdd: false,
      requiresSignIn: true,
    );

    final [b, updated] = library.current.own;
    expect((updated.friendsCanAdd, updated.requiresSignIn), (false, true));
    expect((b.friendsCanAdd, b.requiresSignIn), (true, false));
  });

  test('a curated playlist can be added and removed', () async {
    await library.setAdded(_curated, added: true);
    await library.setAdded(_curated, added: true);
    expect(library.current.added, [_curated]);

    await library.setAdded(_curated, added: false);
    expect(library.current.added, isEmpty);
  });

  test('liking toggles', () async {
    await library.toggleLike('a');
    expect(library.current.likedTrackIds, {'a'});

    await library.toggleLike('a');
    expect(library.current.likedTrackIds, isEmpty);
  });

  test('changes are announced to listeners', () async {
    final change = library.changes.first;
    await create('Mix');

    expect((await change).own.single.name, 'Mix');
  });
}
