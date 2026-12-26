import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/data/services/firebase/firebase_auth_client.dart';
import 'package:music_player/domain/models/auth_failure.dart';

import '../../../helpers/fake_firebase.dart';

Matcher failsWith(AuthProblem problem) => throwsA(
  isA<AuthFailure>().having((failure) => failure.problem, 'problem', problem),
);

/// A client that always gets the same answer.
FirebaseAuthClient _answering(int code, Object body) => FirebaseAuthClient(
  FakeFirebase.project,
  MockClient((_) async => http.Response(jsonEncode(body), code)),
);

void main() {
  late FakeFirebase firebase;
  late FirebaseAuthClient auth;

  setUp(() {
    firebase = FakeFirebase();
    auth = FirebaseAuthClient(
      FakeFirebase.project,
      firebase.client,
      now: () => firebase.now,
    );
  });

  test('a new account can be signed in to', () async {
    final created = await auth.createAccount('a@x.test', 'secret1');
    final signedIn = await auth.signIn('a@x.test', 'secret1');

    expect(signedIn.userId, created.userId);
    expect(signedIn.email, 'a@x.test');
    expect(signedIn.expires, firebase.now.add(const Duration(hours: 1)));
  });

  test('a refresh token gets a new token for the same person', () async {
    final before = await auth.createAccount('a@x.test', 'secret1');
    final after = await auth.refresh(before.refreshToken, email: 'a@x.test');

    expect(after.userId, before.userId);
    expect(after.email, 'a@x.test');
    expect(after.idToken, isNot(before.idToken));
  });

  test('says what is wrong', () async {
    await auth.createAccount('a@x.test', 'secret1');

    await expectLater(
      auth.createAccount('a@x.test', 'secret1'),
      failsWith(AuthProblem.emailTaken),
    );
    await expectLater(
      auth.createAccount('b@x.test', '123'),
      failsWith(AuthProblem.weakPassword),
    );
    await expectLater(
      auth.createAccount('nonsense', 'secret1'),
      failsWith(AuthProblem.invalidEmail),
    );
    await expectLater(
      auth.signIn('a@x.test', 'wrong'),
      failsWith(AuthProblem.wrongCredentials),
    );
    await expectLater(
      auth.refresh('made-up', email: 'a@x.test'),
      failsWith(AuthProblem.sessionEnded),
    );
  });

  test('knows the other answers Firebase gives', () async {
    for (final (message, problem) in [
      ('EMAIL_NOT_FOUND', AuthProblem.wrongCredentials),
      ('INVALID_PASSWORD', AuthProblem.wrongCredentials),
      ('TOO_MANY_ATTEMPTS_TRY_LATER : Try later', AuthProblem.tooManyAttempts),
      ('USER_DISABLED', AuthProblem.accountDisabled),
      ('INVALID_REFRESH_TOKEN', AuthProblem.sessionEnded),
      ('OPERATION_NOT_ALLOWED', AuthProblem.unavailable),
      ('Something new', AuthProblem.unavailable),
    ]) {
      final client = _answering(400, {
        'error': {'code': 400, 'message': message},
      });
      await expectLater(
        client.signIn('a@x.test', 'secret1'),
        failsWith(problem),
        reason: message,
      );
    }
  });

  test('a broken answer is no crash', () async {
    await expectLater(
      _answering(503, 'gateway').signIn('a@x.test', 'secret1'),
      failsWith(AuthProblem.unavailable),
    );
    await expectLater(
      _answering(200, {}).signIn('a@x.test', 'secret1'),
      failsWith(AuthProblem.unavailable),
    );
  });

  test('no internet is told apart', () async {
    firebase.isOffline = true;
    await expectLater(
      auth.signIn('a@x.test', 'secret1'),
      failsWith(AuthProblem.noConnection),
    );
  });

  test('asking for a reset does not tell who has an account', () async {
    await auth.sendPasswordReset('nobody@x.test');
    await _answering(400, {
      'error': {'code': 400, 'message': 'EMAIL_NOT_FOUND'},
    }).sendPasswordReset('nobody@x.test');
  });

  test('keeps emails and passwords out of addresses', () async {
    final urls = <Uri>[];
    final client = FirebaseAuthClient(
      FakeFirebase.project,
      MockClient((request) async {
        urls.add(request.url);
        return http.Response('{}', 500);
      }),
    );
    await expectLater(client.signIn('a@x.test', 'secret1'), throwsA(anything));

    expect(urls.single.toString(), isNot(contains('x.test')));
    expect(urls.single.toString(), isNot(contains('secret1')));
  });
}
