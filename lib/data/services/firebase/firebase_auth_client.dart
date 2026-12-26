import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../domain/models/auth_failure.dart';
import 'firebase_project.dart';

/// A signed-in account, as Firebase hands it out.
class AuthTokens {
  const AuthTokens({
    required this.userId,
    required this.email,
    required this.idToken,
    required this.refreshToken,
    required this.expires,
  });

  final String userId;
  final String email;

  /// Opens the account's data until [expires].
  final String idToken;

  /// Gets the next [idToken], for as long as the password stays the same.
  final String refreshToken;
  final DateTime expires;
}

/// Firebase's sign-in service, over its REST interface:
/// https://firebase.google.com/docs/reference/rest/auth
///
/// Its Android library does the same, but isn't free software and so can't be
/// part of this app. Every method throws an [AuthFailure] when it doesn't work.
class FirebaseAuthClient {
  FirebaseAuthClient(this._project, this._client, {this._now = DateTime.now});

  static const _timeout = Duration(seconds: 15);
  static const _accounts = 'identitytoolkit.googleapis.com';

  final FirebaseProject _project;
  final http.Client _client;
  final DateTime Function() _now;

  Future<AuthTokens> createAccount(String email, String password) =>
      _enter('signUp', email, password);

  Future<AuthTokens> signIn(String email, String password) =>
      _enter('signInWithPassword', email, password);

  Future<AuthTokens> _enter(String how, String email, String password) => _post(
    _accounts,
    '/v1/accounts:$how',
    json: {'email': email, 'password': password, 'returnSecureToken': true},
    read: (answer) => AuthTokens(
      userId: answer['localId']! as String,
      email: answer['email']! as String,
      idToken: answer['idToken']! as String,
      refreshToken: answer['refreshToken']! as String,
      expires: _expiry(answer['expiresIn']),
    ),
  );

  Future<AuthTokens> refresh(String refreshToken, {required String email}) =>
      _post(
        'securetoken.googleapis.com',
        '/v1/token',
        form: {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
        read: (answer) => AuthTokens(
          userId: answer['user_id']! as String,
          email: email,
          idToken: answer['id_token']! as String,
          refreshToken: answer['refresh_token']! as String,
          expires: _expiry(answer['expires_in']),
        ),
      );

  /// Succeeds for an address without an account too, so nobody can find out who
  /// has one.
  Future<void> sendPasswordReset(String email) => _post(
    _accounts,
    '/v1/accounts:sendOobCode',
    json: {'requestType': 'PASSWORD_RESET', 'email': email},
    accepts: 'EMAIL_NOT_FOUND',
    read: (_) {},
  );

  Future<void> deleteAccount(String idToken) => _post(
    _accounts,
    '/v1/accounts:delete',
    json: {'idToken': idToken},
    read: (_) {},
  );

  DateTime _expiry(Object? seconds) =>
      _now().add(Duration(seconds: int.parse(seconds! as String)));

  Future<T> _post<T>(
    String host,
    String path, {
    required T Function(Map<String, Object?> answer) read,
    Map<String, Object?>? json,
    Map<String, String>? form,
    String? accepts,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.https(host, path, {'key': _project.apiKey}),
            headers: {if (json != null) 'Content-Type': 'application/json'},
            body: json == null ? form : jsonEncode(json),
          )
          .timeout(_timeout);
      final answer =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
      if (response.statusCode == 200) return read(answer);
      final error = answer['error']! as Map<String, Object?>;
      // Some come with an explanation: "WEAK_PASSWORD : Password should be…".
      final code = (error['message']! as String).split(' ').first;
      if (code == accepts) return read(const {});
      throw AuthFailure(_problems[code] ?? AuthProblem.unavailable);
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      // Errors too: an answer of the wrong shape fails a cast.
      throw AuthFailure(
        isConnectionProblem(error)
            ? AuthProblem.noConnection
            : AuthProblem.unavailable,
      );
    }
  }

  static const _problems = {
    'EMAIL_EXISTS': AuthProblem.emailTaken,
    'EMAIL_NOT_FOUND': AuthProblem.wrongCredentials,
    'INVALID_PASSWORD': AuthProblem.wrongCredentials,
    'INVALID_LOGIN_CREDENTIALS': AuthProblem.wrongCredentials,
    'WEAK_PASSWORD': AuthProblem.weakPassword,
    'PASSWORD_DOES_NOT_MEET_REQUIREMENTS': AuthProblem.weakPassword,
    'MISSING_PASSWORD': AuthProblem.weakPassword,
    'INVALID_EMAIL': AuthProblem.invalidEmail,
    'MISSING_EMAIL': AuthProblem.invalidEmail,
    'TOO_MANY_ATTEMPTS_TRY_LATER': AuthProblem.tooManyAttempts,
    'USER_DISABLED': AuthProblem.accountDisabled,
    'TOKEN_EXPIRED': AuthProblem.sessionEnded,
    'USER_NOT_FOUND': AuthProblem.sessionEnded,
    'INVALID_REFRESH_TOKEN': AuthProblem.sessionEnded,
    'INVALID_ID_TOKEN': AuthProblem.sessionEnded,
  };
}

/// Whether [error] means that Firebase wasn't reached.
bool isConnectionProblem(Object error) =>
    error is http.ClientException ||
    error is IOException ||
    error is TimeoutException;
