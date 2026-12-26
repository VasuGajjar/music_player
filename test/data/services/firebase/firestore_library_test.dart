import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/firebase/credentials.dart';
import 'package:music_player/data/services/firebase/firebase_auth_client.dart';
import 'package:music_player/data/services/firebase/firestore_library.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playlist.dart';

import '../../../helpers/fake_firebase.dart';
import '../../../helpers/playlists.dart';
import '../../../helpers/tracks.dart';

void main() {
  late FakeFirebase firebase;
  late FirestoreLibrary remote;
  late Credentials me;

  Future<Credentials> signUp(String email) async {
    final auth = FirebaseAuthClient(FakeFirebase.project, firebase.client);
    final tokens = await auth.createAccount(email, 'secret1');
    return Credentials(userId: tokens.userId, token: tokens.idToken);
  }

  setUp(() async {
    firebase = FakeFirebase()..now = DateTime.now();
    remote = FirestoreLibrary(FakeFirebase.project, firebase.client);
    me = await signUp('a@x.test');
    firebase.requests.clear();
  });

  Future<RemoteLibrary> put(Library library) async =>
      remote.save(me, from: await remote.load(me), to: library);

  test('a new account holds nothing', () async {
    final loaded = await remote.load(me);
    expect(loaded.library, const Library());
    expect(loaded.revision, isNull);
  });

  test('a library comes back the same, in order', () async {
    final library = Library(
      own: [...SampleCatalog.library.own, playlist('last')],
      added: [playlist('yt-b', own: false), playlist('yt-a', own: false)],
      likedTrackIds: const {'x', 'y'},
    );
    final saved = await put(library);
    final loaded = await remote.load(me);

    expect(saved.library, library);
    expect(loaded.library, library);
    expect(loaded.revision, saved.revision);
  });

  test('an unchanged account costs one read', () async {
    final saved = await put(Library(own: [playlist('a'), playlist('b')]));
    firebase.requests.clear();

    expect(await remote.load(me, known: saved), same(saved));
    expect(firebase.requests, ['GET users/${me.userId}']);
  });

  test('writes only the playlists that changed', () async {
    final saved = await put(
      Library(own: [playlist('a'), playlist('b'), playlist('c')]),
    );
    final before = {...firebase.documents};
    final next = await remote.save(
      me,
      from: saved,
      to: Library(
        own: [
          playlist('a'),
          playlist('b', songs: ['new']),
        ],
      ),
    );

    final path = 'users/${me.userId}';
    final now = firebase.documents;
    expect(now['$path/playlists/a'], before['$path/playlists/a']);
    expect(now['$path/playlists/b'], isNot(before['$path/playlists/b']));
    expect(now.keys, isNot(contains('$path/playlists/c')));
    expect(next.revision, isNot(saved.revision));
    expect((await remote.load(me)).library, next.library);
  });

  test('saving no change asks Firebase nothing', () async {
    final library = Library(own: [playlist('a')]);
    final saved = await put(library);
    firebase.requests.clear();

    expect(await remote.save(me, from: saved, to: library), same(saved));
    expect(firebase.requests, isEmpty);
  });

  test('a change to one song counts as news for other phones', () async {
    final saved = await put(Library(own: [playlist('a')]));
    final next = await put(
      Library(
        own: [
          playlist('a', songs: ['x']),
        ],
      ),
    );

    // The list of playlists is the same, yet the account has to look changed.
    expect(next.revision, isNot(saved.revision));
    expect((await remote.load(me, known: saved)).library, next.library);
  });

  test('refuses to save over a change it has not seen', () async {
    final seen = await put(Library(own: [playlist('a')]));
    await put(Library(own: [playlist('a'), playlist('b')]));
    final before = {...firebase.documents};

    await expectLater(
      remote.save(me, from: seen, to: const Library()),
      throwsA(isA<RemoteLibraryChanged>()),
    );
    expect(firebase.documents, before);
  });

  test('two phones cannot both be the first', () async {
    final empty = await remote.load(me);
    await put(Library(own: [playlist('a')]));

    await expectLater(
      remote.save(
        me,
        from: empty,
        to: Library(own: [playlist('b')]),
      ),
      throwsA(isA<RemoteLibraryChanged>()),
    );
  });

  test('leaves out a playlist that is too long, and says so', () async {
    final long = playlist(
      'long',
      songs: [for (var i = 0; i < 6000; i++) 'song-number-$i'],
    );
    final saved = await put(Library(own: [playlist('a'), long]));

    expect(saved.library.own, [playlist('a')]);
    expect((await remote.load(me)).library.own, [playlist('a')]);
  });

  test('a playlist that grew too long keeps its last short version', () async {
    final short = playlist('a', songs: ['x']);
    await put(Library(own: [short]));
    final saved = await put(
      Library(
        own: [
          playlist('a', songs: [for (var i = 0; i < 6000; i++) 'song-$i']),
        ],
      ),
    );
    expect(saved.library.own, [short]);
  });

  test('a library too big for one request is sent in parts', () async {
    final big = [
      for (var i = 0; i < 40; i++)
        playlist('p$i', songs: [for (var j = 0; j < 2000; j++) '$i-song-$j']),
    ];
    final saved = await put(Library(own: big, likedTrackIds: const {'x'}));

    expect(saved.library.own, big);
    final loaded = await remote.load(me);
    expect(loaded.library.own, big);
    expect(loaded.revision, saved.revision);
  });

  test('reads more playlists than fit on a page', () async {
    final many = [for (var i = 0; i < 250; i++) playlist('p$i')];
    await put(Library(own: many));

    expect((await remote.load(me)).library.own, many);
  });

  test('copes with any characters in names and ids', () async {
    final odd = Library(own: [playlist('a b+c%2F?&#ગ', name: 'ગીતો 🎧 "/\\')]);
    await put(odd);
    expect((await remote.load(me)).library, odd);

    await put(const Library());
    expect((await remote.load(me)).library, const Library());
  });

  test('nobody reaches the data of another', () async {
    await put(Library(own: [playlist('a')]));
    final other = await signUp('b@x.test');
    final posing = Credentials(userId: me.userId, token: other.token);

    await expectLater(remote.load(posing), throwsA(isA<FirestoreException>()));
    expect((await remote.load(other)).library, const Library());
  });

  test('erasing leaves nothing', () async {
    await put(Library(own: [playlist('a'), playlist('b')]));
    final other = await signUp('b@x.test');
    await remote.save(
      other,
      from: await remote.load(other),
      to: Library(own: [playlist('theirs')]),
    );
    await remote.erase(me);

    expect(
      firebase.documents.keys.where((k) => k.startsWith('users/${me.userId}')),
      isEmpty,
    );
    expect((await remote.load(other)).library.own, [playlist('theirs')]);
    await remote.erase(me); // Nothing left is fine too.
  });

  test('a playlist of a kind this version does not know is an error', () async {
    // Not something to skip: it would then look deleted.
    await put(Library(own: [playlist('a')]));
    final path = 'users/${me.userId}/playlists/a';
    firebase.documents[path] = (
      fields: {
        'content': {'stringValue': '{"id":"a","name":"A","source":"tape"}'},
      },
      updateTime: 'x',
    );
    await expectLater(remote.load(me), throwsA(anything));
  });

  test('a playlist missing from the list is still found', () async {
    // As when another phone saves while this one reads.
    await put(Library(own: [playlist('a')]));
    final listed = firebase.documents['users/${me.userId}']!;
    await put(Library(own: [playlist('b'), playlist('a')]));
    firebase.documents['users/${me.userId}'] = listed;

    final loaded = await remote.load(me);
    expect([for (final p in loaded.library.own) p.id], ['b', 'a']);
    expect(loaded.library.own.first.source, PlaylistSource.own);
  });

  test('songs of any length survive', () async {
    final library = Library(
      own: [
        playlist('a', songs: ['x', 'y']),
      ],
    );
    await put(library);
    expect((await remote.load(me)).library.own.single.tracks, [
      track('x'),
      track('y'),
    ]);
  });
}
