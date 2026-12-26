# Rejoy

A music player for Android. It plays from YouTube Music, without an account and
without ads, and is free software.

- Browse new releases, moods and playlists, and search for songs, artists and
  playlists
- Artists have a profile with their top songs, albums and playlists: tap the name
  in the player
- Songs only: music videos never show up in a search, and sit below the songs in
  playlists
- Plays in the background, with controls on the lock screen
- Saves songs to the phone, for offline listening
- Playlists, likes and history stay on the phone. With an account, which is
  optional, playlists and likes are on all your phones

It is not affiliated with YouTube or Google. Using YouTube this way is against
its terms of service.

## Structure

The app follows Flutter's
[architecture guide](https://docs.flutter.dev/app-architecture/guide): screens
are grouped by feature, while data and models, which nearly every screen uses,
are shared.

```
lib/
├── main.dart
├── app.dart                  app-wide cubits, theme, router
├── licenses.dart             licences to show in settings
├── config/dependencies.dart  picks the implementation behind each repository
├── routing/                  every address, and the page it opens
├── domain/models/            Track, Playlist, Download, ... (plain Dart)
├── data/
│   ├── repositories/         the app's state, and the rules for changing it
│   └── services/             YouTube Music, Firebase, audio, files, samples
├── media_session/            playback as Android shows it: lock screen, headset
└── ui/
    ├── core/                 theme, formatters, widgets shared by features
    ├── shell/                tabs and mini player
    └── home/ search/ mood/ artist/ library/ playlist/ player/ join/ account/
        settings/
        ├── cubit/            what the screen shows
        └── widgets/          the screen and its parts
assets/                       covers and icons (SVG), font
firebase/                     who may read and change what in the database
test/                         mirrors lib/
```

- Dependencies point one way: widgets → cubits → repositories → services.
- `domain/` and `data/repositories/` don't import Flutter. A service may, when it
  wraps a plugin or talks to the Android side.
- Repositories expose `current` and `changes`. Cubits turn those into state for
  one screen.
- Colours and text styles come from `ui/core/theme/`, never from a widget.

## Where the music comes from

There is no official way to do this, so it takes two unofficial ones.

**What there is to play** comes from the JSON that YouTube Music's own website
uses. `InnerTubeClient` asks for a page and `music_parser.dart` turns it into
models. Every item says whether it is a song or a video, which is how videos are
kept out.

**The sound** comes from links that only YouTube can hand out.
[NewPipeExtractor](https://github.com/TeamNewPipe/NewPipeExtractor) gets them, in
`YouTubeStreams.kt`. YouTube often cuts such a link off, at once or after about a
minute. `ResumingAudioReader` then gets a new one and carries on from the same
byte. The player and downloads both read through it.

### When it stops working

It will, now and then: YouTube changes things without notice.

1. Find out which half broke:

   ```bash
   flutter test --tags live --run-skipped
   ```

   This asks the real YouTube Music for every kind of page. If it fails, the
   parser needs a fix. The recorded answers in `test/fixtures/` show what it
   expects.
2. If that passes but nothing plays, update NewPipeExtractor in
   `android/app/build.gradle.kts` to its
   [latest release](https://github.com/TeamNewPipe/NewPipeExtractor/releases).
   From v0.27.2 on it needs Kotlin 2.5, set in `android/settings.gradle.kts`.
3. To test the sound by itself, on a device or emulator:

   ```bash
   flutter test integration_test/playback_test.dart
   ```

## Accounts

Accounts are kept by a [Firebase](https://firebase.google.com) project of your
own. Without one the app works too, but doesn't offer to sign in.

Firebase's Android libraries for this aren't all free software, so they can't be
combined with NewPipeExtractor. The app uses Firebase's REST interfaces instead:
`FirebaseAuthClient` signs in, and `FirestoreLibrary` loads and saves playlists.

The phone's own copy is the one that counts. `FirebaseSyncRepository` merges it
with the account's when the app starts or comes back into view, and shortly after
every change. `library_merge.dart` has the rules for what wins.

### Setting it up

1. Install the [Firebase CLI](https://firebase.google.com/docs/cli), then create a
   project and put this app in it:

   ```bash
   firebase login
   firebase projects:create your-project-id
   firebase apps:create WEB Rejoy --project your-project-id
   ```

2. Choose where the database will be, in `firebase.json`. It can't be moved
   later. Then create it, publish the rules and switch on signing in:

   ```bash
   firebase deploy --only firestore,auth --project your-project-id
   ```

   Right after creating a project this may fail for a few minutes with a
   permission error.

3. Copy `firebase_project.example.json` to `firebase_project.json`, which git
   ignores, and fill in what this prints:

   ```bash
   firebase apps:sdkconfig WEB --project your-project-id
   ```

4. Name that file whenever you run or build the app:

   ```bash
   flutter run --dart-define-from-file=firebase_project.json
   ```

## What is still made up

`lib/config/dependencies.dart` decides what the app runs on: `live()` for real,
`sample()` for tests. Sharing a playlist with friends only exists in the second.
`Session.hasSharing` keeps it out of sight.

## Tests

```bash
flutter test
```

Widget tests run the whole app on sample data, so there is nothing to mock. Tests
of accounts use `FakeFirebase`. To check that the real one answers the same way,
and that the rules keep accounts apart, run its emulators (this needs Java 25):

```bash
firebase emulators:exec --project demo-rejoy "flutter test --tags firebase --run-skipped"
```

## Building a release

Create a key once, and keep it safe: updates must be signed with the same one.

```bash
keytool -genkey -v -keystore ~/rejoy.jks -keyalg RSA -keysize 2048 -validity 10000 -alias rejoy
```

Describe it in `android/key.properties`, which git ignores:

```properties
storeFile=/home/you/rejoy.jks
storePassword=...
keyAlias=rejoy
keyPassword=...
```

Then build one APK for each kind of processor. Leave out the last part to build
without accounts:

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=firebase_project.json
```

## Licence

[GNU General Public License 3.0](LICENSE), as NewPipeExtractor requires. Whoever
you give the app to may ask for its source code.

The font is Schibsted Grotesk, under the
[SIL Open Font License](assets/fonts/OFL.txt). Other libraries are listed in the
app under Settings, Licences.
