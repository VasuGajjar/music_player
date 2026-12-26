import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/repositories/firebase_session_repository.dart';
import 'package:music_player/data/repositories/firebase_sync_repository.dart';
import 'package:music_player/data/repositories/in_memory_library_repository.dart';
import 'package:music_player/data/repositories/in_memory_settings_repository.dart';
import 'package:music_player/data/services/firebase/firebase_auth_client.dart';
import 'package:music_player/data/services/firebase/firestore_library.dart';
import 'package:music_player/data/services/json_models.dart';
import 'package:music_player/data/services/json_store.dart';
import 'package:music_player/data/services/network_monitor.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playlist.dart';
import 'package:music_player/domain/models/sync_state.dart';

import '../../helpers/fake_firebase.dart';
import '../../helpers/playlists.dart';
import '../../helpers/tracks.dart';

const _email = 'a@x.test';
const _password = 'secret1';

class _FakeNetwork implements NetworkMonitor {
  final _changes = StreamController<Network>.broadcast();

  @override
  Network current = Network.unmetered;

  @override
  Stream<Network> get changes => _changes.stream;

  void become(Network network) => _changes.add(current = network);
}

/// The parts of the app that matter here, on a phone with files of its own.
class _Phone {
  _Phone(this.firebase, this.folder, {this.delay = const Duration(hours: 1)});

  final FakeFirebase firebase;
  final Directory folder;

  /// Long, so tests decide when to sync.
  final Duration delay;

  final network = _FakeNetwork();
  final settings = InMemorySettingsRepository();
  late InMemoryLibraryRepository library;
  late FirebaseSessionRepository session;
  late FirebaseSyncRepository sync;
  late JsonStore<Library> _libraryFile;

  File file(String name) => File('${folder.path}/$name');

  Future<void> start() async {
    _libraryFile = JsonStore(
      file('library.json'),
      toJson: libraryToJson,
      fromJson: libraryFromJson,
    );
    final accountFile = JsonStore(
      file('account.json'),
      toJson: StoredAccount.write,
      fromJson: StoredAccount.read,
    );
    final kept = await _libraryFile.load();
    final agreed = AgreedLibraries(Directory('${folder.path}/synced'));
    if (kept == null) await agreed.forgetAll();
    library = InMemoryLibraryRepository(kept ?? const Library());
    library.changes.listen(_libraryFile.save);
    final remote = FirestoreLibrary(FakeFirebase.project, firebase.client);
    session = FirebaseSessionRepository(
      auth: FirebaseAuthClient(
        FakeFirebase.project,
        firebase.client,
        now: () => firebase.now,
      ),
      store: accountFile,
      initial: await accountFile.load(),
      eraseData: (credentials) async {
        await remote.erase(credentials);
        await agreed.forget(credentials.userId);
      },
      now: () => firebase.now,
    );
    sync = FirebaseSyncRepository(
      session: session,
      remote: remote,
      library: library,
      keepLibrary: () => _libraryFile.save(library.current),
      agreed: agreed,
      settings: settings,
      network: network,
      delay: delay,
    );
    await sync.syncNow();
  }

  /// Waits for the files to be written, as Android nearly always does.
  Future<void> stop() async {
    await Future<void>.delayed(Duration.zero);
    await _libraryFile.save(library.current);
    sync.dispose();
    session.dispose();
    library.dispose();
  }

  Future<void> restart() async {
    await stop();
    await start();
  }

  Future<void> signIn() async {
    await session.signIn(_email, _password);
    await sync.syncNow();
  }

  Future<Playlist> create(String name, [List<String> songs = const []]) async {
    final playlist = await library.createPlaylist(
      name: name,
      friendsCanAdd: true,
    );
    for (final song in songs) {
      await library.addTrack(playlist.id, track(song));
    }
    return playlist;
  }

  List<String> get names => [for (final p in library.current.own) p.name];

  List<String> songs(String name) =>
      songsOf(library.current.own.firstWhere((p) => p.name == name));
}

void main() {
  late FakeFirebase firebase;
  late Directory folder;
  late _Phone a;
  late _Phone b;

  Future<_Phone> phone(String name, {Duration? delay}) async {
    final phone = _Phone(
      firebase,
      Directory('${folder.path}/$name')..createSync(),
      delay: delay ?? const Duration(hours: 1),
    );
    await phone.start();
    addTearDown(() => phone.stop());
    return phone;
  }

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('sync');
    addTearDown(() => folder.deleteSync(recursive: true));
    firebase = FakeFirebase();
    a = await phone('a');
    b = await phone('b');
    await a.session.createAccount(_email, _password);
    await a.sync.syncNow();
  });

  test('playlists and likes appear on the other phone', () async {
    await a.create('Mix', ['x', 'y']);
    await a.library.toggleLike('x');
    await a.library.setAdded(playlist('yt', own: false), added: true);
    await a.sync.syncNow();
    await b.signIn();

    expect(b.library.current, a.library.current);
    expect(b.sync.current, const SyncState(SyncStatus.upToDate));
  });

  test('without an account nothing leaves the phone', () async {
    firebase.requests.clear();
    await b.create('Mix');
    await b.sync.syncNow();

    expect(firebase.requests, isEmpty);
    expect(b.sync.current.status, SyncStatus.off);
  });

  test('signing in combines what both have', () async {
    await a.create('From A', ['x']);
    await a.sync.syncNow();
    await b.create('From B', ['y']);
    await b.signIn();
    await a.sync.syncNow();

    expect(b.names, ['From B', 'From A']);
    expect(a.names, unorderedEquals(b.names));
  });

  test('changes and deletions travel both ways', () async {
    final mix = await a.create('Mix', ['x', 'y']);
    await a.create('Old');
    await a.sync.syncNow();
    await b.signIn();

    await b.library.renamePlaylist(mix.id, 'Better mix');
    await b.library.removeTrack(mix.id, 'x');
    await b.library.deletePlaylist(
      b.library.current.own.firstWhere((p) => p.name == 'Old').id,
    );
    await b.sync.syncNow();
    await a.sync.syncNow();
    expect(a.names, ['Better mix']);
    expect(a.songs('Better mix'), ['y']);

    await a.library.deletePlaylist(mix.id);
    await a.sync.syncNow();
    await b.sync.syncNow();
    expect(b.names, isEmpty);
  });

  test('songs added on two phones while offline are both kept', () async {
    final mix = await a.create('Mix', ['x']);
    await a.sync.syncNow();
    await b.signIn();

    a.network.current = b.network.current = Network.none;
    await a.library.addTrack(mix.id, track('from-a'));
    await b.library.addTrack(mix.id, track('from-b'));
    await a.sync.syncNow();
    await b.sync.syncNow();
    expect(a.sync.current.status, SyncStatus.waiting);

    a.network.current = b.network.current = Network.unmetered;
    await a.sync.syncNow();
    await b.sync.syncNow();
    await a.sync.syncNow();
    expect(a.songs('Mix'), ['x', 'from-a', 'from-b']);
    expect(b.songs('Mix'), a.songs('Mix'));
  });

  test('changes made without internet survive a restart', () async {
    await a.create('Mix', ['x']);
    await a.sync.syncNow();
    firebase.isOffline = true;
    await a.create('Later');
    await a.sync.syncNow();
    expect(a.sync.current.status, SyncStatus.waiting);
    await a.restart();

    firebase.isOffline = false;
    await a.sync.syncNow();
    await b.signIn();
    expect(b.names, ['Later', 'Mix']);
  });

  test('two phones saving at once lose nothing', () async {
    await b.signIn();
    await a.create('From A');
    await b.create('From B');
    await Future.wait([a.sync.syncNow(), b.sync.syncNow()]);
    await a.sync.syncNow();
    await b.sync.syncNow();

    expect(a.names, unorderedEquals(['From A', 'From B']));
    expect(b.names, unorderedEquals(['From A', 'From B']));
  });

  test('a change made during a sync is kept, and synced next', () async {
    final mix = await a.create('Mix', ['x']);
    firebase.onRequest = (request) async {
      if (!request.contains('commit')) return;
      firebase.onRequest = null;
      await a.library.addTrack(mix.id, track('meanwhile'));
    };
    await a.sync.syncNow();
    expect(a.songs('Mix'), ['x', 'meanwhile']);

    await a.sync.syncNow();
    await b.signIn();
    expect(b.songs('Mix'), ['x', 'meanwhile']);
  });

  test('a save whose answer got lost is not repeated or undone', () async {
    final mix = await a.create('Mix', ['x']);
    firebase.losesNextCommitAnswer = true;
    await a.sync.syncNow();
    expect(a.sync.current.status, SyncStatus.waiting);

    await a.library.addTrack(mix.id, track('y'));
    await a.restart();
    await a.sync.syncNow();
    await b.signIn();
    expect(b.names, ['Mix']);
    expect(b.songs('Mix'), ['x', 'y']);
  });

  test('killed before this phone kept the result, nothing is deleted', () async {
    await b.signIn();
    await a.create('From A');
    await a.sync.syncNow();
    final before = b.file('library.json').existsSync()
        ? b.file('library.json').readAsStringSync()
        : null;
    final synced = {
      for (final f in Directory('${b.folder.path}/synced').listSync())
        f.path: (f as File).readAsStringSync(),
    };
    // What is saved first is the library. Killed right after, only that is new.
    await b.sync.syncNow();
    synced.forEach((path, text) => File(path).writeAsStringSync(text));
    await b.restart();
    expect(b.names, ['From A']);

    // And killed before that, neither is.
    if (before != null) b.file('library.json').writeAsStringSync(before);
    synced.forEach((path, text) => File(path).writeAsStringSync(text));
    await b.restart();
    expect(b.names, ['From A']);
    await a.sync.syncNow();
    expect(a.names, ['From A']);
  });

  test('a phone that lost its library gets it back', () async {
    await a.create('Mix', ['x']);
    await a.sync.syncNow();
    await a.stop();
    a.file('library.json').writeAsStringSync('{"half a fi');
    await a.start();

    expect(a.names, ['Mix']);
    await b.signIn();
    expect(b.names, ['Mix']);
  });

  test('an account that was emptied does not empty the phone', () async {
    await a.create('Mix', ['x']);
    await a.sync.syncNow();
    firebase.documents.clear();
    await a.sync.syncNow();

    expect(a.names, ['Mix']);
    await b.signIn();
    expect(b.names, ['Mix']);
  });

  test('deleting the account leaves playlists on both phones', () async {
    await a.create('Mix', ['x']);
    await a.sync.syncNow();
    await b.signIn();
    await b.session.deleteAccount(_password);
    expect(b.names, ['Mix']);
    expect(firebase.documents, isEmpty);

    // The other phone finds out, and doesn't put anything back.
    await a.sync.syncNow();
    expect(a.names, ['Mix']);
    expect(a.session.current.needsNewSignIn, isTrue);
    expect(a.sync.current.status, SyncStatus.off);
    expect(firebase.documents, isEmpty);
  });

  test('signed out, playlists stay and changes wait for signing in', () async {
    final mix = await a.create('Mix', ['x']);
    await a.create('Goes');
    await a.sync.syncNow();
    await a.session.signOut();
    await a.library.deletePlaylist(a.library.current.own.first.id);
    await a.library.addTrack(mix.id, track('y'));
    await a.sync.syncNow();
    expect(a.names, ['Mix']);

    await a.signIn();
    await b.signIn();
    expect(b.names, ['Mix']);
    expect(b.songs('Mix'), ['x', 'y']);
  });

  test('signing out half way through changes nothing here', () async {
    await a.create('Mix');
    await a.sync.syncNow();
    firebase.onRequest = (request) async {
      if (request.contains('playlists')) await b.session.signOut();
    };
    await b.signIn();

    expect(b.names, isEmpty);
    expect(b.sync.current.status, SyncStatus.off);
  });

  test('says which playlist is too long, and syncs the rest', () async {
    final long = await a.create('Endless');
    await a.create('Short', ['x']);
    await a.library.replace(
      a.library.current.copyWith(
        own: [
          for (final p in a.library.current.own)
            p.id == long.id
                ? playlist(
                    p.id,
                    name: p.name,
                    songs: [for (var i = 0; i < 6000; i++) 'song-$i'],
                  )
                : p,
        ],
      ),
    );
    await a.sync.syncNow();
    expect(
      a.sync.current,
      const SyncState(SyncStatus.upToDate, tooLong: ['Endless']),
    );
    await a.sync.syncNow();
    expect(a.names, ['Short', 'Endless']);

    await b.signIn();
    expect(b.names, ['Short']);
  });

  test('offline mode uses no internet, and catches up after', () async {
    await a.settings.setOffline(true);
    await a.create('Mix');
    firebase.requests.clear();
    await a.sync.syncNow();
    expect(firebase.requests, isEmpty);
    expect(a.sync.current.status, SyncStatus.waiting);

    final done = a.sync.changes.firstWhere(
      (state) => state.status == SyncStatus.upToDate,
    );
    await a.settings.setOffline(false);
    await done;
    await b.signIn();
    expect(b.names, ['Mix']);
  });

  test('a problem at Firebase shows, and is no crash', () async {
    await a.create('Mix');
    firebase.onRequest = (_) => throw StateError('surprise');
    await a.sync.syncNow();
    expect(a.sync.current.status, SyncStatus.failed);

    firebase.onRequest = null;
    await a.sync.syncNow();
    expect(a.sync.current.status, SyncStatus.upToDate);
  });

  test('syncs by itself: after a change, and when internet returns', () async {
    final c = await phone('c', delay: const Duration(milliseconds: 20));
    Future<void> upToDate() => c.sync.changes.firstWhere(
      (state) => state.status == SyncStatus.upToDate,
    );
    var done = upToDate();
    await c.session.signIn(_email, _password);
    await done;

    done = upToDate();
    await c.create('Mix', ['x', 'y']);
    await done;
    await a.sync.syncNow();
    expect(a.songs('Mix'), ['x', 'y']);

    c.network.become(Network.none);
    await c.create('Later');
    await c.sync.syncNow();
    done = upToDate();
    c.network.become(Network.metered);
    await done;
    await a.sync.syncNow();
    expect(a.names, ['Later', 'Mix']);
  });

  test('what a sync brings in does not set off another', () async {
    await a.create('Mix');
    await a.sync.syncNow();
    final c = await phone('c', delay: const Duration(milliseconds: 5));
    await c.signIn();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    firebase.requests.clear();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(c.names, ['Mix']);
    expect(firebase.requests, isEmpty);
  });
}
