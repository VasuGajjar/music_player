import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/library.dart';
import '../../../domain/models/playlist.dart';
import '../json_models.dart';
import 'credentials.dart';
import 'firebase_project.dart';

typedef _Json = Map<String, Object?>;

/// What an account holds.
class RemoteLibrary {
  const RemoteLibrary(this.library, this.revision);

  final Library library;

  /// Differs whenever the account has changed. Null if nothing was ever saved
  /// to it, or if it was erased.
  final String? revision;
}

/// The account changed since it was loaded, so nothing was saved.
class RemoteLibraryChanged implements Exception {
  const RemoteLibraryChanged();
}

/// Firestore answered, but not with what was asked for.
class FirestoreException implements Exception {
  const FirestoreException(this.statusCode, this.status);

  final int statusCode;

  /// Firestore's name for the problem, such as `PERMISSION_DENIED`.
  final String? status;

  @override
  String toString() => 'Firestore answered with $statusCode, $status';
}

/// Libraries in Firestore, over its REST interface:
/// https://firebase.google.com/docs/firestore/use-rest-api
///
/// `users/{id}` holds the likes and the order of the playlists, and
/// `users/{id}/playlists/{id}` a playlist each. Their `content` is the same
/// JSON as in the files on the phone. `users/{id}` changes with every save, so
/// it alone tells whether there is anything new.
class FirestoreLibrary {
  FirestoreLibrary(this._project, this._client);

  static const _timeout = Duration(seconds: 30);
  static const _pageSize = 100;

  /// Firestore takes documents of up to 1 MiB, names and all.
  static const _maxContentBytes = 1000000;

  /// And 10 MiB at a time, of which JSON's escapes take their part.
  static const _maxCommitBytes = 4000000;

  final FirebaseProject _project;
  final http.Client _client;

  String get _root => 'projects/${_project.id}/databases/(default)/documents';

  /// What the account holds now. Gives back [known] if that is still it.
  Future<RemoteLibrary> load(
    Credentials credentials, {
    RemoteLibrary? known,
  }) async {
    final account = await _account(credentials);
    if (account == null) return const RemoteLibrary(Library(), null);
    final revision = account['updateTime']! as String;
    if (revision == known?.revision) return known!;

    final playlists = <String, Playlist>{};
    String? page;
    do {
      final answer = await _send(
        credentials,
        'GET',
        ['users', credentials.userId, 'playlists'],
        query: {'pageSize': '$_pageSize', 'pageToken': ?page},
      );
      for (final document in (answer['documents'] as List? ?? const [])) {
        final playlist = playlistFromJson(_contentOf(document as _Json));
        playlists[playlist.id] = playlist;
      }
      page = answer['nextPageToken'] as String?;
    } while (page != null && page.isNotEmpty);

    final content = _contentOf(account) as _Json;
    List<Playlist> sorted(String list, PlaylistSource source) {
      final listed = [for (final id in content[list]! as List) ?playlists[id]];
      final ids = {for (final p in listed) p.id};
      return [
        // Saved by another phone since the list was read.
        for (final p in playlists.values)
          if (p.source == source && !ids.contains(p.id)) p,
        ...listed,
      ];
    }

    return RemoteLibrary(
      Library(
        own: sorted('own', PlaylistSource.own),
        added: sorted('added', PlaylistSource.youtubeMusic),
        likedTrackIds: (content['liked']! as List).cast<String>().toSet(),
      ),
      revision,
    );
  }

  /// Makes the account hold [to] instead of [from], all at once unless that is
  /// too much to send. Throws [RemoteLibraryChanged] if it holds something else
  /// by now.
  ///
  /// Gives back what it holds then. Playlists that are too long for Firestore
  /// are not in there, or are as they were.
  Future<RemoteLibrary> save(
    Credentials credentials, {
    required RemoteLibrary from,
    required Library to,
  }) async {
    final before = {
      for (final p in [...from.library.own, ...from.library.added]) p.id: p,
    };
    final writes = <_Json>[];
    var room = _maxCommitBytes;
    var isPart = false;

    /// Adds what it takes to store [playlist], and returns what the account
    /// will hold of it.
    Playlist? store(Playlist playlist) {
      final held = before.remove(playlist.id);
      if (playlist == held) return playlist;
      final json = playlistToJson(playlist);
      final size = utf8.encode(jsonEncode(json)).length;
      if (size > _maxContentBytes) return held;
      if (size > room) {
        isPart = true;
        return held;
      }
      room -= size;
      writes.add(_write(_playlistName(credentials, playlist.id), json));
      return playlist;
    }

    final stored = Library(
      own: [for (final playlist in to.own) ?store(playlist)],
      added: [for (final playlist in to.added) ?store(playlist)],
      likedTrackIds: to.likedTrackIds,
    );
    if (stored == from.library) return from;

    writes.addAll([
      for (final id in before.keys) {'delete': _playlistName(credentials, id)},
      {
        ..._write(_accountName(credentials), {
          'own': [for (final p in stored.own) p.id],
          'added': [for (final p in stored.added) p.id],
          'liked': stored.likedTrackIds.toList(),
        }),
        'currentDocument': _still(from.revision),
      },
    ]);
    final results = await _commit(credentials, writes);
    final saved = RemoteLibrary(stored, results.last['updateTime']! as String);
    return isPart ? save(credentials, from: saved, to: to) : saved;
  }

  /// Deletes everything the account holds.
  Future<void> erase(Credentials credentials) async {
    for (var attempt = 1; ; attempt++) {
      final held = await load(credentials);
      if (held.revision == null) return;
      try {
        await _commit(credentials, [
          for (final p in [...held.library.own, ...held.library.added])
            {'delete': _playlistName(credentials, p.id)},
          {
            'delete': _accountName(credentials),
            'currentDocument': _still(held.revision),
          },
        ]);
        return;
      } on RemoteLibraryChanged {
        if (attempt == 3) rethrow;
      }
    }
  }

  Future<_Json?> _account(Credentials credentials) async {
    try {
      return await _send(credentials, 'GET', ['users', credentials.userId]);
    } on FirestoreException catch (exception) {
      if (exception.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<List<_Json>> _commit(
    Credentials credentials,
    List<_Json> writes,
  ) async {
    try {
      final answer = await _send(
        credentials,
        'POST',
        const [],
        body: {'writes': writes},
      );
      return (answer['writeResults']! as List).cast();
    } on FirestoreException catch (exception) {
      const changed = {
        'FAILED_PRECONDITION',
        'ALREADY_EXISTS',
        'NOT_FOUND',
        'ABORTED',
      };
      if (changed.contains(exception.status)) {
        throw const RemoteLibraryChanged();
      }
      rethrow;
    }
  }

  String _accountName(Credentials credentials) =>
      '$_root/users/${credentials.userId}';

  String _playlistName(Credentials credentials, String id) =>
      '${_accountName(credentials)}/playlists/${_documentId(id)}';

  /// Ids come from YouTube, so nothing guarantees that they have no slash.
  static String _documentId(String playlistId) =>
      Uri.encodeComponent(playlistId);

  static _Json _write(String name, Object? content) => {
    'update': {
      'name': name,
      'fields': {
        'content': {'stringValue': jsonEncode(content)},
      },
    },
    // Without it, saving the same list of playlists again wouldn't count as a
    // change, and other phones wouldn't look for what else is new.
    'updateTransforms': [
      {'fieldPath': 'changedAt', 'setToServerValue': 'REQUEST_TIME'},
    ],
  };

  static _Json _still(String? revision) =>
      revision == null ? {'exists': false} : {'updateTime': revision};

  static Object? _contentOf(_Json document) {
    final fields = document['fields']! as _Json;
    return jsonDecode((fields['content']! as _Json)['stringValue']! as String);
  }

  /// Asks about the document or collection at [path], or commits [body].
  Future<_Json> _send(
    Credentials credentials,
    String method,
    List<String> path, {
    Map<String, String>? query,
    _Json? body,
  }) async {
    final request =
        http.Request(
            method,
            Uri(
              scheme: 'https',
              host: 'firestore.googleapis.com',
              pathSegments: [
                'v1',
                ..._root.split('/').take(4),
                body == null ? 'documents' : 'documents:commit',
                ...path,
              ],
              queryParameters: query,
            ),
          )
          ..headers['Authorization'] = 'Bearer ${credentials.token}'
          ..headers['Content-Type'] = 'application/json';
    if (body != null) request.body = jsonEncode(body);
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(_timeout);
    final answer = _read(response);
    if (response.statusCode == 200) return answer!;
    throw FirestoreException(
      response.statusCode,
      (answer?['error'] as _Json?)?['status'] as String?,
    );
  }

  static _Json? _read(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes)) as _Json;
    } on Object {
      if (response.statusCode == 200) rethrow;
      return null; // The status code says enough.
    }
  }
}
