# Viber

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
- Playlists, likes and history stay on the phone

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
│   └── services/             YouTube Music, audio, files, sample catalogue
├── media_session/            playback as Android shows it: lock screen, headset
└── ui/
    ├── core/                 theme, formatters, widgets shared by features
    ├── shell/                tabs and mini player
    └── home/ search/ mood/ artist/ library/ playlist/ player/ join/ settings/
        ├── cubit/            what the screen shows
        └── widgets/          the screen and its parts
assets/                       covers and icons (SVG), font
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

## What is still made up

`lib/config/dependencies.dart` decides what the app runs on: `live()` for real,
`sample()` for tests. Accounts and sharing only exist in the second. To add
them, implement `SessionRepository` and `LibraryRepository`.

## Tests

```bash
flutter test
```

Widget tests run the whole app on sample data, so there is nothing to mock.

## Building a release

Create a key once, and keep it safe: updates must be signed with the same one.

```bash
keytool -genkey -v -keystore ~/viber.jks -keyalg RSA -keysize 2048 -validity 10000 -alias viber
```

Describe it in `android/key.properties`, which git ignores:

```properties
storeFile=/home/you/viber.jks
storePassword=...
keyAlias=viber
keyPassword=...
```

Then build one APK for each kind of processor:

```bash
flutter build apk --release --split-per-abi
```

## Licence

[GNU General Public License 3.0](LICENSE), as NewPipeExtractor requires. Whoever
you give the app to may ask for its source code.

The font is Schibsted Grotesk, under the
[SIL Open Font License](assets/fonts/OFL.txt). Other libraries are listed in the
app under Settings, Licences.
