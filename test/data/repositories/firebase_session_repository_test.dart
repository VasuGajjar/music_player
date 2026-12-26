import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/firebase_session_repository.dart';
import 'package:music_player/data/services/firebase/firebase_auth_client.dart';
import 'package:music_player/data/services/json_store.dart';
import 'package:music_player/domain/models/auth_failure.dart';

import '../../helpers/fake_firebase.dart';
import '../services/firebase/firebase_auth_client_test.dart' show failsWith;

const _email = 'a@x.test';
const _password = 'secret1';

void main() {
  late FakeFirebase firebase;
  late Directory folder;
  late List<String> erased;
  late Future<void> Function() onErase;

  setUp(() {
    firebase = FakeFirebase();
    folder = Directory.systemTemp.createTempSync('session');
    erased = [];
    onErase = () async {};
  });
  tearDown(() => folder.deleteSync(recursive: true));

  JsonStore<StoredAccount?> store() => JsonStore(
    File('${folder.path}/account.json'),
    toJson: StoredAccount.write,
    fromJson: StoredAccount.read,
  );

  /// What happens when the app starts.
  Future<FirebaseSessionRepository> start() async {
    final session = FirebaseSessionRepository(
      auth: FirebaseAuthClient(
        FakeFirebase.project,
        firebase.client,
        now: () => firebase.now,
      ),
      store: store(),
      initial: await store().load(),
      eraseData: (credentials) async {
        await onErase();
        erased.add(credentials.userId);
      },
      now: () => firebase.now,
    );
    addTearDown(session.dispose);
    return session;
  }

  test('starts out as a guest who can sign in, but not share', () async {
    final session = await start();

    expect(session.current.canSignIn, isTrue);
    expect(session.current.signedIn, isFalse);
    expect(await session.credentials(), isNull);
  });

  test('creating an account signs in to it', () async {
    final session = await start();
    await session.createAccount(' $_email ', _password);

    expect(session.current.signedIn, isTrue);
    expect(session.current.email, _email);
    expect(session.current.canShare, isFalse);
    expect((await session.credentials())!.userId, firebase.userId(_email));
  });

  test(
    'stays signed in after a restart, without keeping the password',
    () async {
      await (await start()).createAccount(_email, _password);
      final again = await start();

      expect(again.current.signedIn, isTrue);
      expect(again.current.email, _email);
      expect((await again.credentials())!.userId, firebase.userId(_email));
      final kept = File('${folder.path}/account.json').readAsStringSync();
      expect(kept, isNot(contains(_password)));
    },
  );

  test('a wrong password changes nothing', () async {
    final session = await start();
    await expectLater(
      session.signIn(_email, _password),
      failsWith(AuthProblem.wrongCredentials),
    );
    expect(session.current.signedIn, isFalse);
  });

  test('reuses a token for as long as it lasts, then renews it', () async {
    final session = await start();
    await session.createAccount(_email, _password);
    final first = await session.credentials();
    expect((await session.credentials())!.token, first!.token);

    firebase.now = firebase.now.add(const Duration(minutes: 59, seconds: 30));
    final renewed = await session.credentials();
    expect(renewed!.token, isNot(first.token));
    expect((await session.credentials())!.token, renewed.token);
  });

  test('renews once for everyone who asks meanwhile', () async {
    await (await start()).createAccount(_email, _password);
    final session = await start();
    firebase.requests.clear();
    await Future.wait([for (var i = 0; i < 5; i++) session.credentials()]);

    expect(firebase.requests, ['POST token']);
  });

  test('a session that Firebase ended has to be signed in to again', () async {
    await (await start()).createAccount(_email, _password);
    firebase.changePassword(_email, 'another1');
    final session = await start();
    expect(await session.credentials(), isNull);
    expect(session.current.needsNewSignIn, isTrue);
    expect(session.current.email, _email);

    // Also after another restart.
    final again = await start();
    expect(again.current.needsNewSignIn, isTrue);
    await again.signIn(_email, 'another1');
    expect(again.current.signedIn, isTrue);
    expect(again.current.needsNewSignIn, isFalse);
  });

  test('having no internet is no reason to sign out', () async {
    await (await start()).createAccount(_email, _password);
    final session = await start();
    firebase.isOffline = true;
    await expectLater(
      session.credentials(),
      failsWith(AuthProblem.noConnection),
    );
    expect(session.current.signedIn, isTrue);

    firebase.isOffline = false;
    expect(await session.credentials(), isNotNull);
  });

  test('signing out is remembered', () async {
    final session = await start();
    await session.createAccount(_email, _password);
    await session.signOut();
    expect(session.current.signedIn, isFalse);
    expect(session.current.email, isNull);
    expect(await session.credentials(), isNull);

    expect((await start()).current.signedIn, isFalse);
  });

  test('signing out while a token is renewed stays signed out', () async {
    await (await start()).createAccount(_email, _password);
    final session = await start();
    firebase.onRequest = (_) => session.signOut();

    expect(await session.credentials(), isNull);
    expect(session.current.signedIn, isFalse);
    expect((await start()).current.signedIn, isFalse);
  });

  group('Deleting the account', () {
    test('needs the password', () async {
      final session = await start();
      await session.createAccount(_email, _password);
      await expectLater(
        session.deleteAccount('wrong'),
        failsWith(AuthProblem.wrongCredentials),
      );

      expect(session.current.signedIn, isTrue);
      expect(erased, isEmpty);
      expect(firebase.hasAccount(_email), isTrue);
    });

    test('erases what it holds, then the account', () async {
      final session = await start();
      await session.createAccount(_email, _password);
      final id = firebase.userId(_email);
      onErase = () async {
        // Signed out by now, so nothing is synced to it any more.
        expect(session.current.signedIn, isFalse);
        expect(firebase.hasAccount(_email), isTrue);
      };
      await session.deleteAccount(_password);

      expect(erased, [id]);
      expect(firebase.hasAccount(_email), isFalse);
      expect(session.current.signedIn, isFalse);
      expect((await start()).current.signedIn, isFalse);
    });

    test('that fails half way leaves you signed in to try again', () async {
      final session = await start();
      await session.createAccount(_email, _password);
      onErase = () async => throw const AuthFailure(AuthProblem.noConnection);
      await expectLater(
        session.deleteAccount(_password),
        failsWith(AuthProblem.noConnection),
      );

      expect(session.current.signedIn, isTrue);
      expect(await session.credentials(), isNotNull);
      expect(firebase.hasAccount(_email), isTrue);
    });
  });
}
