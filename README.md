# Viber

A new music player

The screens and flows are complete, on made-up data: playback, saving, sign-in
and sharing are simulated, there is no sound yet, and nothing is kept when the
app restarts.

## Structure

The app follows Flutter's
[architecture guide](https://docs.flutter.dev/app-architecture/guide): screens
are grouped by feature, while data and models, which nearly every screen uses,
are shared.

```
lib/
├── main.dart
├── app.dart                  app-wide cubits, theme, router
├── config/dependencies.dart  picks the implementation behind each repository
├── routing/                  every address, and the page it opens
├── domain/models/            Track, Playlist, Download, ... (plain Dart)
├── data/
│   ├── repositories/         the app's state, and the rules for changing it
│   └── services/             audio engine, sample catalogue
└── ui/
    ├── core/                 theme, formatters, widgets shared by features
    ├── shell/                tabs and mini player
    └── home/ search/ library/ playlist/ player/ join/ settings/
        ├── cubit/            what the screen shows
        └── widgets/          the screen and its parts
assets/                       covers and icons (SVG), font
test/                         mirrors lib/
```

- Dependencies point one way: widgets → cubits → repositories → services.
- `domain/` and `data/` don't import Flutter.
- Repositories expose `current` and `changes`. Cubits turn those into state for
  one screen.
- Colours and text styles come from `ui/core/theme/`, never from a widget.

## Swapping sample data for real services

Each piece sits behind an interface. Write a new implementation, then change the
matching line in `lib/config/dependencies.dart`. Screens and cubits stay as they
are.

| To add | Implement | Replaces |
|---|---|---|
| Sound | `AudioEngine` | `SimulatedAudioEngine` |
| YouTube Music | `CatalogRepository` | `SampleCatalogRepository` |
| Real downloads | `DownloadRepository` | `SimulatedDownloadRepository` |
| Accounts | `SessionRepository` | `InMemorySessionRepository` |
| Playlists that last, sharing | `LibraryRepository` | `InMemoryLibraryRepository` |
| Settings that last | `SettingsRepository` | `InMemorySettingsRepository` |

Three things to know when you do:

- `Track` has no stream address yet. An audio engine will need one.
- Search runs on every keystroke. Add a short delay in `SearchCubit` before
  putting it on a network.
- "Save on Wi-Fi only" is remembered but has no effect until downloads are real.

## Tests

```bash
flutter test
```

Widget tests run the whole app on the in-memory repositories, so there is nothing
to mock.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
