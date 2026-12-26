import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/data/services/firebase/firebase_project.dart';

typedef _Json = Map<String, Object?>;

/// Answers like Firebase's sign-in service and database do over REST, from
/// memory, with the rules in `firebase/firestore.rules`.
class FakeFirebase {
  static const project = FirebaseProject(id: 'viber-test', apiKey: 'test-key');

  /// What Firestore allows for one document.
  static const _maxDocumentBytes = 1048576;

  /// And for one request.
  static const _maxRequestBytes = 10485760;

  late final http.Client client = MockClient(_answer);

  /// The time on Firebase's side and, in tests, everywhere else.
  DateTime now = DateTime.utc(2026, 12, 26, 12);

  /// Whether requests fail before they arrive.
  bool isOffline = false;

  /// Makes the next answer to a commit get lost on its way back.
  bool losesNextCommitAnswer = false;

  /// Runs before each request is answered.
  FutureOr<void> Function(String request)? onRequest;

  /// Every request so far, such as `GET users/u1`.
  final requests = <String>[];

  /// Documents by path, such as `users/u1/playlists/mix`.
  final documents = <String, ({_Json fields, String updateTime})>{};

  final _users = <String, ({String id, String password})>{};
  final _idTokens = <String, ({String userId, DateTime expires})>{};
  final _refreshTokens = <String, String>{};
  int _ticks = 0;

  bool hasAccount(String email) => _users.containsKey(email);

  String userId(String email) => _users[email]!.id;

  void changePassword(String email, String password) {
    _users[email] = (id: _users[email]!.id, password: password);
    _refreshTokens.removeWhere((_, userId) => userId == _users[email]!.id);
  }

  Future<http.Response> _answer(http.Request request) async {
    if (isOffline) throw http.ClientException('No internet', request.url);
    final path = Uri.decodeComponent(request.url.path);
    final name = switch (request.url.host) {
      'firestore.googleapis.com' =>
        '${request.method} ${path.split('/documents').last.replaceFirst('/', '')}',
      _ => '${request.method} ${path.split('/').last}',
    };
    requests.add(name);
    await onRequest?.call(name);
    try {
      final answer = request.url.host == 'firestore.googleapis.com'
          ? _database(request, path)
          : _signIn(request, path);
      return _respond(200, answer);
    } on _Refusal catch (refusal) {
      return _respond(refusal.code, {
        'error': {
          'code': refusal.code,
          'message': refusal.message,
          'status': refusal.status,
        },
      });
    }
  }

  static http.Response _respond(int code, _Json body) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    code,
    headers: {'content-type': 'application/json; charset=UTF-8'},
  );

  // Signing in.

  _Json _signIn(http.Request request, String path) {
    if (request.url.queryParameters['key'] != project.apiKey) {
      throw const _Refusal(400, 'API key not valid.', 'INVALID_ARGUMENT');
    }
    if (request.url.host == 'securetoken.googleapis.com') {
      return _refresh(request.bodyFields);
    }
    final body = jsonDecode(request.body) as _Json;
    return switch (path.split(':').last) {
      'signUp' => _signUp(body),
      'signInWithPassword' => _signInWithPassword(body),
      'sendOobCode' => _sendReset(body),
      'delete' => _deleteAccount(body),
      _ => throw const _Refusal(404, 'Not found', 'NOT_FOUND'),
    };
  }

  _Json _signUp(_Json body) {
    final email = _email(body);
    final password = body['password']! as String;
    if (_users.containsKey(email)) throw const _Refusal(400, 'EMAIL_EXISTS');
    if (password.length < 6) {
      throw const _Refusal(
        400,
        'WEAK_PASSWORD : Password should be at least 6 characters',
      );
    }
    _users[email] = (id: 'u${_users.length + 1}', password: password);
    return _tokens(email);
  }

  _Json _signInWithPassword(_Json body) {
    final email = _email(body);
    if (_users[email] == null || _users[email]!.password != body['password']) {
      throw const _Refusal(400, 'INVALID_LOGIN_CREDENTIALS');
    }
    return _tokens(email);
  }

  _Json _sendReset(_Json body) {
    assert(body['requestType'] == 'PASSWORD_RESET');
    // Firebase doesn't say whether there is such an account.
    return {'email': _email(body)};
  }

  _Json _deleteAccount(_Json body) {
    final userId = _userOf(body['idToken']! as String);
    if (userId == null) throw const _Refusal(400, 'INVALID_ID_TOKEN');
    _users.removeWhere((_, user) => user.id == userId);
    return {};
  }

  _Json _refresh(Map<String, String> form) {
    assert(form['grant_type'] == 'refresh_token');
    final token = form['refresh_token']!;
    final userId = _refreshTokens[token];
    if (userId == null) throw const _Refusal(400, 'TOKEN_EXPIRED');
    if (!_users.values.any((user) => user.id == userId)) {
      throw const _Refusal(400, 'USER_NOT_FOUND');
    }
    return {
      'id_token': _newIdToken(userId),
      'refresh_token': token,
      'expires_in': '3600',
      'user_id': userId,
    };
  }

  String _email(_Json body) {
    final email = body['email']! as String;
    if (!email.contains('@')) throw const _Refusal(400, 'INVALID_EMAIL');
    return email.toLowerCase();
  }

  _Json _tokens(String email) {
    final userId = _users[email]!.id;
    final refresh = 'refresh-$userId-${_ticks++}';
    _refreshTokens[refresh] = userId;
    return {
      'localId': userId,
      'email': email,
      'idToken': _newIdToken(userId),
      'refreshToken': refresh,
      'expiresIn': '3600',
    };
  }

  String _newIdToken(String userId) {
    final token = 'id-$userId-${_ticks++}';
    _idTokens[token] = (
      userId: userId,
      expires: now.add(const Duration(hours: 1)),
    );
    return token;
  }

  /// Whose token this is. As with Firebase, it outlives a deleted account.
  String? _userOf(String token) {
    final known = _idTokens[token];
    return known == null || known.expires.isBefore(now) ? null : known.userId;
  }

  // The database.

  static const _root =
      'projects/viber-test/databases/(default)/documents'; // As in names.

  _Json _database(http.Request request, String path) {
    final token = request.headers['Authorization']?.replaceFirst('Bearer ', '');
    final userId = token == null ? null : _userOf(token);
    if (userId == null) throw const _Refusal(401, '', 'UNAUTHENTICATED');
    if (request.bodyBytes.length > _maxRequestBytes) {
      throw const _Refusal(400, 'Request too large.');
    }
    if (path == '/v1/$_root:commit') {
      return _commit(jsonDecode(request.body) as _Json, userId);
    }
    final target = path.replaceFirst('/v1/$_root/', '');
    _authorize(target, userId);
    if (target.split('/').length.isEven) {
      if (!documents.containsKey(target)) {
        throw const _Refusal(404, 'Document not found.', 'NOT_FOUND');
      }
      return _document(target);
    }
    return _list(target, request.url.queryParameters);
  }

  _Json _list(String collection, Map<String, String> query) {
    final all = [
      for (final path in documents.keys)
        if (path.startsWith('$collection/')) path,
    ]..sort();
    final start = int.parse(query['pageToken'] ?? '0');
    final end = start + int.parse(query['pageSize'] ?? '20');
    return {
      if (all.isNotEmpty)
        'documents': [
          for (final path in all.skip(start).take(end - start)) _document(path),
        ],
      if (end < all.length) 'nextPageToken': '$end',
    };
  }

  _Json _commit(_Json body, String userId) {
    final writes = (body['writes']! as List).cast<_Json>();
    final results = <_Json>[];
    final changes = <String, ({_Json fields, String updateTime})?>{};
    final time = now.add(Duration(microseconds: _ticks++)).toIso8601String();
    for (final write in writes) {
      final update = write['update'] as _Json?;
      final path = (update?['name'] ?? write['delete']!)
          .toString()
          .replaceFirst('$_root/', '');
      _authorize(path, userId);
      _checkPrecondition(write['currentDocument'] as _Json?, documents[path]);
      if (update == null) {
        changes[path] = null;
        results.add({});
        continue;
      }
      final fields = {
        ...update['fields']! as _Json,
        for (final transform
            in (write['updateTransforms'] as List? ?? []).cast<_Json>())
          if (transform['setToServerValue'] == 'REQUEST_TIME')
            transform['fieldPath']! as String: {'timestampValue': time},
      };
      if (utf8.encode(jsonEncode(fields)).length > _maxDocumentBytes) {
        throw const _Refusal(400, 'Too large.', 'INVALID_ARGUMENT');
      }
      // Writing what is already there doesn't count as a change.
      final before = documents[path];
      final isSame =
          before != null && jsonEncode(before.fields) == jsonEncode(fields);
      changes[path] = isSame ? before : (fields: fields, updateTime: time);
      results.add({'updateTime': changes[path]!.updateTime});
    }
    changes.forEach(
      (path, document) => document == null
          ? documents.remove(path)
          : documents[path] = document,
    );
    if (losesNextCommitAnswer) {
      losesNextCommitAnswer = false;
      throw http.ClientException('Connection closed');
    }
    return {'writeResults': results, 'commitTime': time};
  }

  static void _checkPrecondition(
    _Json? wanted,
    ({_Json fields, String updateTime})? found,
  ) {
    if (wanted == null) return;
    if (wanted['exists'] == false && found != null) {
      throw const _Refusal(409, 'Document already exists', 'ALREADY_EXISTS');
    }
    final time = wanted['updateTime'];
    if (time != null && time != found?.updateTime) {
      throw const _Refusal(400, 'Has changed', 'FAILED_PRECONDITION');
    }
  }

  static void _authorize(String path, String userId) {
    if (path != 'users/$userId' && !path.startsWith('users/$userId/')) {
      throw const _Refusal(403, 'Not allowed.', 'PERMISSION_DENIED');
    }
  }

  _Json _document(String path) => {
    'name': '$_root/$path',
    'fields': documents[path]!.fields,
    'updateTime': documents[path]!.updateTime,
  };
}

class _Refusal implements Exception {
  const _Refusal(this.code, this.message, [this.status = 'INVALID_ARGUMENT']);

  final int code;
  final String message;
  final String status;
}
