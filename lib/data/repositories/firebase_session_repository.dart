import 'dart:async';

import '../../domain/models/auth_failure.dart';
import '../../domain/models/session.dart';
import '../services/firebase/credentials.dart';
import '../services/firebase/firebase_auth_client.dart';
import '../services/json_store.dart';
import 'observed.dart';
import 'session_repository.dart';

/// What this phone remembers about the account it is signed in to.
class StoredAccount {
  const StoredAccount({
    required this.userId,
    required this.email,
    required this.refreshToken,
  });

  final String userId;
  final String email;

  /// Null once Firebase refused it, until the password is entered again.
  final String? refreshToken;

  static Object? write(StoredAccount? account) => account == null
      ? null
      : {
          'userId': account.userId,
          'email': account.email,
          'refreshToken': account.refreshToken,
        };

  static StoredAccount? read(Object? json) => switch (json) {
    null => null,
    _ => StoredAccount(
      userId: (json as Map<String, Object?>)['userId']! as String,
      email: json['email']! as String,
      refreshToken: json['refreshToken'] as String?,
    ),
  };
}

/// Accounts kept by Firebase.
class FirebaseSessionRepository implements SessionRepository {
  FirebaseSessionRepository({
    required this._auth,
    required this._store,
    required this._eraseData,
    StoredAccount? initial,
    this._now = DateTime.now,
  }) : _account = initial,
       _session = Observed(_sessionOf(initial));

  final FirebaseAuthClient _auth;
  final JsonStore<StoredAccount?> _store;

  /// Deletes everything an account holds.
  final Future<void> Function(Credentials credentials) _eraseData;
  final DateTime Function() _now;
  final Observed<Session> _session;

  StoredAccount? _account;
  AuthTokens? _tokens;
  Future<AuthTokens?>? _renewal;

  @override
  Session get current => _session.value;

  @override
  Stream<Session> get changes => _session.changes;

  /// Whose account this is, or null when signed out.
  String? get userId => current.signedIn ? _account?.userId : null;

  @override
  Future<void> createAccount(String email, String password) async =>
      _enter(await _auth.createAccount(email.trim(), password));

  @override
  Future<void> signIn(String email, String password) async =>
      _enter(await _auth.signIn(email.trim(), password));

  @override
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email.trim());

  @override
  Future<void> signOut() => _become(null);

  @override
  Future<void> deleteAccount(String password) async {
    // Also proves to Firebase that this is recent enough to delete.
    final tokens = await _auth.signIn(_account!.email, password);
    // First, so nothing is synced to an account that is being emptied.
    await signOut();
    try {
      await _eraseData(
        Credentials(userId: tokens.userId, token: tokens.idToken),
      );
      await _auth.deleteAccount(tokens.idToken);
    } on Object {
      await _enter(tokens);
      rethrow;
    }
  }

  /// What it takes to reach the account's data now, or null when signed out.
  /// Throws an [AuthFailure] if that can't be found out.
  ///
  /// With [renew], checks that the account still exists.
  Future<Credentials?> credentials({bool renew = false}) async {
    var tokens = _tokens;
    if (renew || tokens == null || !_lasts(tokens)) {
      tokens = await (_renewal ??= _renew().whenComplete(
        () => _renewal = null,
      ));
    }
    return tokens == null
        ? null
        : Credentials(userId: tokens.userId, token: tokens.idToken);
  }

  @override
  void dispose() => _session.close();

  bool _lasts(AuthTokens tokens) =>
      tokens.expires.difference(_now()) > const Duration(minutes: 1);

  /// Null if there is no account, or if it was left meanwhile.
  Future<AuthTokens?> _renew() async {
    final account = _account;
    final refreshToken = account?.refreshToken;
    if (account == null || refreshToken == null) return null;
    try {
      final tokens = await _auth.refresh(refreshToken, email: account.email);
      if (!identical(_account, account)) return null;
      await _enter(tokens);
      return tokens;
    } on AuthFailure catch (failure) {
      if (failure.problem != AuthProblem.sessionEnded &&
          failure.problem != AuthProblem.accountDisabled) {
        rethrow;
      }
      if (identical(_account, account)) {
        await _become(
          StoredAccount(
            userId: account.userId,
            email: account.email,
            refreshToken: null,
          ),
        );
      }
      return null;
    }
  }

  Future<void> _enter(AuthTokens tokens) => _become(
    StoredAccount(
      userId: tokens.userId,
      email: tokens.email,
      refreshToken: tokens.refreshToken,
    ),
    tokens: tokens,
  );

  Future<void> _become(StoredAccount? account, {AuthTokens? tokens}) {
    _account = account;
    _tokens = tokens;
    if (!_session.isClosed) _session.value = _sessionOf(account);
    return _store.save(account);
  }

  static Session _sessionOf(StoredAccount? account) => Session(
    displayName: 'You',
    email: account?.email,
    signedIn: account?.refreshToken != null,
    // Nothing answers a share link yet.
    hasSharing: false,
  );
}
