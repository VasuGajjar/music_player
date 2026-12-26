import 'dart:async';
import 'dart:io';

import '../../domain/models/auth_failure.dart';
import '../../domain/models/library.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/sync_state.dart';
import '../services/firebase/firebase_auth_client.dart';
import '../services/firebase/firestore_library.dart';
import '../services/json_models.dart';
import '../services/json_store.dart';
import '../services/network_monitor.dart';
import 'firebase_session_repository.dart';
import 'library_merge.dart';
import 'library_repository.dart';
import 'observed.dart';
import 'settings_repository.dart';
import 'sync_repository.dart';

/// What this phone and each account last agreed on, in a file per account.
/// Comparing with it tells something new from something deleted.
class AgreedLibraries {
  AgreedLibraries(this._folder);

  final Directory _folder;
  final _stores = <String, JsonStore<RemoteLibrary>>{};
  final _known = <String, RemoteLibrary?>{};

  JsonStore<RemoteLibrary> _storeOf(String userId) => _stores[userId] ??=
      JsonStore(_fileOf(userId), toJson: _write, fromJson: _read);

  File _fileOf(String userId) => File('${_folder.path}/$userId.json');

  Future<RemoteLibrary?> operator [](String userId) async =>
      _known[userId] ??= await _storeOf(userId).load();

  Future<void> keep(String userId, RemoteLibrary library) async {
    await _storeOf(userId).save(library);
    _known[userId] = library;
  }

  Future<void> forget(String userId) async {
    _known.remove(userId);
    final file = _fileOf(userId);
    if (await file.exists()) await file.delete();
  }

  /// For when the library on this phone was lost. Everything in it would look
  /// deleted.
  Future<void> forgetAll() async {
    _known.clear();
    if (await _folder.exists()) await _folder.delete(recursive: true);
  }

  static Object? _write(RemoteLibrary remote) => {
    'revision': remote.revision,
    'library': libraryToJson(remote.library),
  };

  static RemoteLibrary _read(Object? json) {
    final map = json! as Map<String, Object?>;
    return RemoteLibrary(
      libraryFromJson(map['library']),
      map['revision'] as String?,
    );
  }
}

/// Keeps the library on this phone and the one in the account the same.
///
/// The one on this phone is what the app shows and changes, with or without
/// internet. A sync merges both, saves the result to the account, then to the
/// phone, then to [AgreedLibraries]. Stopped anywhere in between, the next one
/// finds everything still there.
class FirebaseSyncRepository implements SyncRepository {
  FirebaseSyncRepository({
    required this._session,
    required this._remote,
    required this._library,
    required this._keepLibrary,
    required this._agreed,
    required this._settings,
    required this._network,
    this._delay = const Duration(seconds: 2),
  }) {
    _subscriptions = [
      _session.changes.listen((_) => syncNow()),
      _network.changes.listen((_) => syncNow()),
      _settings.changes
          .map((settings) => settings.offline)
          .distinct()
          .listen((_) => syncNow()),
      _library.changes.listen((library) {
        if (library != _brought) _syncIn(_delay);
      }),
    ];
    unawaited(syncNow());
  }

  static const _retryAfter = Duration(minutes: 5);
  static const _attempts = 3;

  final FirebaseSessionRepository _session;
  final FirestoreLibrary _remote;
  final LibraryRepository _library;

  /// Completes once the library as it is now is in its file.
  final Future<void> Function() _keepLibrary;
  final AgreedLibraries _agreed;
  final SettingsRepository _settings;
  final NetworkMonitor _network;

  /// How long to wait for more changes after one.
  final Duration _delay;

  final _state = Observed(const SyncState(SyncStatus.off));
  late final List<StreamSubscription<void>> _subscriptions;
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;

  /// What the last sync changed the library to.
  Library? _brought;

  @override
  SyncState get current => _state.value;

  @override
  Stream<SyncState> get changes => _state.changes;

  @override
  Future<void> syncNow() {
    _timer?.cancel();
    _again = true;
    return _running ??= _run().whenComplete(() => _running = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _state.close();
  }

  void _syncIn(Duration delay) {
    _timer?.cancel();
    if (!_state.isClosed) _timer = Timer(delay, syncNow);
  }

  Future<void> _run() async {
    while (_again && !_state.isClosed) {
      _again = false;
      final next = await _sync();
      if (!_state.isClosed) _state.value = next;
    }
  }

  Future<SyncState> _sync() async {
    if (!_session.current.signedIn) return const SyncState(SyncStatus.off);
    if (_settings.current.offline || _network.current == Network.none) {
      return const SyncState(SyncStatus.waiting);
    }
    _state.value = SyncState(SyncStatus.syncing, tooLong: current.tooLong);
    try {
      return await _exchange();
    } on Object catch (error) {
      // Errors too: a playlist of the wrong shape fails a cast.
      _syncIn(_retryAfter);
      final isWaiting =
          isConnectionProblem(error) ||
          error is AuthFailure && error.problem == AuthProblem.noConnection;
      return SyncState(isWaiting ? SyncStatus.waiting : SyncStatus.failed);
    }
  }

  Future<SyncState> _exchange() async {
    const signedOut = SyncState(SyncStatus.off);
    var credentials = await _session.credentials();
    if (credentials == null) return signedOut;
    final userId = credentials.userId;
    var agreed = await _agreed[userId];
    var held = await _remote.load(credentials, known: agreed);
    if (held.revision == null && agreed?.revision != null) {
      // Everything is gone, which no sync does. If the account was deleted, this
      // signs out. If it is still there, it gets everything back.
      credentials = await _session.credentials(renew: true);
      if (credentials == null) return signedOut;
      agreed = null;
    }
    for (var attempt = 1; ; attempt++) {
      final mine = _asStored(_library.current);
      final merged = mergeLibraries(
        base: agreed?.library,
        mine: mine,
        theirs: held.library,
      );
      final RemoteLibrary saved;
      try {
        saved = await _remote.save(credentials, from: held, to: merged);
      } on RemoteLibraryChanged {
        if (attempt == _attempts) rethrow;
        held = await _remote.load(credentials);
        continue;
      }
      if (_session.userId != userId) return signedOut;

      // The user may have changed something since.
      final now = _asStored(_library.current);
      final next = mergeLibraries(base: mine, mine: now, theirs: merged);
      if (next != now) {
        _brought = next;
        await _library.replace(next);
      }
      await _keepLibrary();
      await _agreed.keep(userId, saved);
      return SyncState(
        SyncStatus.upToDate,
        tooLong: _missing(from: saved.library, of: merged),
      );
    }
  }

  static List<String> _missing({required Library from, required Library of}) {
    final there = <Playlist>{...from.own, ...from.added};
    return [
      for (final playlist in [...of.own, ...of.added])
        if (!there.contains(playlist)) playlist.name,
    ];
  }

  /// Without what isn't kept, such as fractions of a second, which would look
  /// like changes.
  static Library _asStored(Library library) =>
      libraryFromJson(libraryToJson(library));
}
