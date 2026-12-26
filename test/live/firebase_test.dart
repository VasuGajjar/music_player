@Tags(['firebase'])
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:music_player/data/services/firebase/credentials.dart';
import 'package:music_player/data/services/firebase/firebase_auth_client.dart';
import 'package:music_player/data/services/firebase/firebase_project.dart';
import 'package:music_player/data/services/firebase/firestore_library.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/auth_failure.dart';
import 'package:music_player/domain/models/library.dart';

import '../data/services/firebase/firebase_auth_client_test.dart'
    show failsWith;
import '../helpers/playlists.dart';

const _project = FirebaseProject(id: 'demo-viber', apiKey: 'demo');

/// Sends what is meant for Firebase to its emulators, on this computer.
class _ToEmulators extends http.BaseClient {
  final _client = http.Client();

  static Uri _local(Uri url) => switch (url.host) {
    'firestore.googleapis.com' => url.replace(
      scheme: 'http',
      host: '127.0.0.1',
      port: 8089,
    ),
    _ => url.replace(
      scheme: 'http',
      host: '127.0.0.1',
      port: 9099,
      path: '/${url.host}${url.path}',
    ),
  };

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final local = http.Request(request.method, _local(request.url))
      ..headers.addAll(request.headers)
      ..bodyBytes = await request.finalize().toBytes();
    return _client.send(local);
  }

  @override
  void close() => _client.close();
}

/// Checks that Firebase answers the way the app and `FakeFirebase` expect, and
/// that `firebase/firestore.rules` keep accounts apart.
void main() {
  late http.Client web;
  late FirebaseAuthClient auth;
  late FirestoreLibrary remote;

  setUpAll(() {
    // Flutter's tests block the network. These are the exception.
    HttpOverrides.global = null;
    web = _ToEmulators();
    auth = FirebaseAuthClient(_project, web);
    remote = FirestoreLibrary(_project, web);
  });

  tearDownAll(() => web.close());

  String newEmail() => 'test-${Random().nextInt(1 << 32)}@example.com';

  Future<Credentials> signUp() async {
    final tokens = await auth.createAccount(newEmail(), 'secret1');
    return Credentials(userId: tokens.userId, token: tokens.idToken);
  }

  test('an account can be made, signed in to, renewed and deleted', () async {
    final email = newEmail();
    final created = await auth.createAccount(email, 'secret1');
    await expectLater(
      auth.createAccount(email, 'secret1'),
      failsWith(AuthProblem.emailTaken),
    );
    await expectLater(
      auth.signIn(email, 'wrong-one'),
      failsWith(AuthProblem.wrongCredentials),
    );
    final signedIn = await auth.signIn(email, 'secret1');
    expect(signedIn.userId, created.userId);
    expect(signedIn.email, email);
    final renewed = await auth.refresh(signedIn.refreshToken, email: email);
    expect(renewed.userId, created.userId);
    await auth.sendPasswordReset(email);
    await auth.sendPasswordReset(newEmail());

    await auth.deleteAccount(renewed.idToken);
    await expectLater(
      auth.signIn(email, 'secret1'),
      failsWith(AuthProblem.wrongCredentials),
    );
    await expectLater(
      auth.refresh(signedIn.refreshToken, email: email),
      failsWith(AuthProblem.sessionEnded),
    );
  });

  test('bad addresses and passwords are told apart', () async {
    await expectLater(
      auth.createAccount('nonsense', 'secret1'),
      failsWith(AuthProblem.invalidEmail),
    );
    await expectLater(
      auth.createAccount(newEmail(), '123'),
      failsWith(AuthProblem.weakPassword),
    );
  });

  test('a library comes back the same', () async {
    final me = await signUp();
    final empty = await remote.load(me);
    expect(empty.revision, isNull);

    final library = Library(
      own: [
        ...SampleCatalog.library.own,
        for (var i = 0; i < 120; i++) playlist('p$i', songs: ['a', 'b']),
        playlist('a b+c%2F?&#ગ', name: 'ગીતો 🎧 "/\\'),
      ],
      added: [playlist('VLRDCLAK5uy_x', own: false)],
      likedTrackIds: const {'x', 'y'},
    );
    final saved = await remote.save(me, from: empty, to: library);
    expect((await remote.load(me)).library, library);
    expect(await remote.load(me, known: saved), same(saved));
  });

  test('every save shows as a change', () async {
    final me = await signUp();
    final first = await remote.save(
      me,
      from: await remote.load(me),
      to: Library(own: [playlist('a')]),
    );
    final second = await remote.save(
      me,
      from: first,
      to: Library(
        own: [
          playlist('a', songs: ['x']),
        ],
      ),
    );
    expect(second.revision, isNot(first.revision));
    expect((await remote.load(me)).revision, second.revision);
  });

  test('a save over changes it has not seen is refused whole', () async {
    final me = await signUp();
    final empty = await remote.load(me);
    final first = await remote.save(
      me,
      from: empty,
      to: Library(own: [playlist('a')]),
    );
    final second = await remote.save(
      me,
      from: first,
      to: Library(own: [playlist('a'), playlist('b')]),
    );
    for (final stale in [empty, first]) {
      await expectLater(
        remote.save(
          me,
          from: stale,
          to: Library(own: [playlist('c')]),
        ),
        throwsA(isA<RemoteLibraryChanged>()),
      );
    }
    expect((await remote.load(me)).library, second.library);
  });

  test(
    'a playlist near the limit is accepted, a longer one left out',
    () async {
      final me = await signUp();
      List<String> songs(int count) => [
        for (var i = 0; i < count; i++) 'song-$i',
      ];
      final fits = playlist('fits', songs: songs(4000));
      final saved = await remote.save(
        me,
        from: await remote.load(me),
        to: Library(
          own: [
            fits,
            playlist('long', songs: songs(8000)),
          ],
        ),
      );
      expect(saved.library.own, [fits]);
      expect((await remote.load(me)).library.own, [fits]);
    },
  );

  test('erasing leaves nothing', () async {
    final me = await signUp();
    await remote.save(
      me,
      from: await remote.load(me),
      to: Library(own: [playlist('a'), playlist('b')]),
    );
    await remote.erase(me);
    final left = await remote.load(me);
    expect((left.library, left.revision), (const Library(), null));
  });

  test('nobody reaches the data of another', () async {
    final me = await signUp();
    final mine = await remote.save(
      me,
      from: await remote.load(me),
      to: Library(own: [playlist('a')]),
    );
    final other = await signUp();
    final posing = Credentials(userId: me.userId, token: other.token);
    final refused = throwsA(
      isA<FirestoreException>().having((e) => e.statusCode, 'status', 403),
    );

    await expectLater(remote.load(posing), refused);
    await expectLater(
      remote.save(posing, from: mine, to: const Library()),
      refused,
    );
    await expectLater(remote.erase(posing), refused);
    expect((await remote.load(me)).library, mine.library);
  });
}
