# Project

How Rejoy is put together. To run it, see [Setup](SETUP.md).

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
├── launcher_widget/          playback on the home screen, drawn in Kotlin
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
models. Every item says whether it is a song, an artist's own video or an upload,
which is how songs stay among themselves and uploads stay out of a search for videos.

**The sound** comes from links that only YouTube can hand out.
[NewPipeExtractor](https://github.com/TeamNewPipe/NewPipeExtractor) gets them, in
`YouTubeStreams.kt`. YouTube often cuts such a link off, at once or after about a
minute. `ResumingAudioReader` then gets a new one and carries on from the same
byte. The player and downloads both read through it.

When one of the two stops working, see
[Contributing](CONTRIBUTING.md#when-the-music-stops).

## The home screen widget

Android draws widgets itself, so this one is in Kotlin, in
`android/app/src/main/kotlin/com/vasugajjar/music_player/widget/`. `LauncherWidget` in
Dart tells it what to show and hears what is tapped. Kotlin keeps the last of that in a
file, so the widget is still right when the app is gone.

- While music plays, its buttons reach the running app.
- While nothing plays, they start `LauncherWidgetService`, which starts the app
  without a screen if need be. So nothing in `main()` or `Dependencies.live()` may wait
  for a screen.
- What the app goes on with is in `player.json`: `PlaybackState.kept`.

## Accounts

Accounts are kept by a [Firebase](https://firebase.google.com) project, which
whoever builds the app [sets up](SETUP.md#accounts).

Firebase's Android libraries for this aren't all free software, so they can't be
combined with NewPipeExtractor. The app uses Firebase's REST interfaces instead:
`FirebaseAuthClient` signs in, and `FirestoreLibrary` loads and saves playlists.

The phone's own copy is the one that counts. `FirebaseSyncRepository` merges it
with the account's when the app starts or comes back into view, and shortly after
every change. `library_merge.dart` has the rules for what wins.

## What is still made up

`lib/config/dependencies.dart` decides what the app runs on: `live()` for real,
`sample()` for tests. Sharing a playlist with friends only exists in the second.
`Session.hasSharing` keeps it out of sight.
