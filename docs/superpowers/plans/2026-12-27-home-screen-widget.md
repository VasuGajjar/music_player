# Home Screen Widget Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A home screen widget that plays, pauses and skips, also after Rejoy was closed.

**Architecture:** `LauncherWidget` in Dart listens to `PlaybackRepository`, as
`MediaSession` does, and tells Kotlin what to show over a method channel. Kotlin
keeps the last of it in a file, draws the widget, and hands taps back. A tap while
nothing runs starts the app's engine without a screen.

**Tech Stack:** Flutter, `material_color_utilities` (Flutter's own, now named in
`pubspec.yaml`), Android `RemoteViews`, OkHttp (already there).

**Spec:** `docs/superpowers/specs/2026-12-27-home-screen-widget-design.md`

## Global Constraints

- Widgets → cubits → repositories → services. No Flutter in `domain/` or
  `data/repositories/`.
- Android 7.0 (API 24) and newer. No new Android libraries.
- Files outlive the app version that wrote them: new fields have defaults.
- "Pick something to play" before anything has played.
- The song and queue stay on the phone.

## Review Focus

1. The song was shuffled when the app closed: turning shuffle off afterwards brings
   the original order back. (Task 1)
2. `player.json` from before this version: opens with an empty player, and shuffle and
   loop as they were. (Task 1)
3. The cover can't be loaded, or arrives after the next song has started: the title is
   right at once, and an old cover never replaces a newer one. (Task 2)
4. Play tapped twice while the app starts: it plays, instead of pausing again. (Task 2)
5. The song on the widget is tapped while the player is open already: no second player
   on top. (Task 3)

## Tasks

### 1. Remembering the song and queue

Files: `lib/domain/models/playback_state.dart`,
`lib/data/repositories/playback_repository.dart`, `lib/data/services/json_models.dart`,
`lib/config/dependencies.dart`; tests `test/domain/models/playback_state_test.dart`,
`test/data/services/json_models_test.dart`,
`test/data/repositories/playback_repository_test.dart`.

Produces:
- `PlaybackState.inOrder → List<Track>`: the queue without the shuffling, or `queue`
  when none is given. Replaces `PlaybackRepository._inOrder`.
- `PlaybackState.kept → PlaybackState`: paused, not buffering, and while it plays with
  the position rounded down to 30 seconds.
- `playerToJson` / `playerFromJson` with `track`, `queue`, `order` (ids, only while
  shuffled), `seconds` and `playlist`.
- `PlaybackRepository.canPlay → bool`: whether the current song may play right now.

Tests: `kept` at 0:59 playing is 0:30, and at 0:59 paused is 0:59. A shuffled player
goes through a file and `setShuffle(false)` restores the order. A file with only
`shuffle` and `loop` gives an empty player. A restored song plays from its position.

- [ ] Failing tests, code, passing tests, commit.

### 2. Telling the widget what to show

Files: `lib/launcher_widget/launcher_widget.dart`,
`lib/ui/core/theme/cover_palette.dart`, `pubspec.yaml`; tests
`test/launcher_widget/launcher_widget_test.dart`,
`test/ui/core/theme/cover_palette_test.dart`.

Produces:
- `CoverPalette.fromPixels(Uint32List argb) → Future<CoverPalette>`.
- `LauncherWidget(PlaybackRepository, SettingsRepository, DownloadRepository)` with
  `Future<void> start()`, `Stream<void> openings` (one listener, keeps what comes
  before it) and `void dispose()`.

The channel is `com.vasugajjar.music_player/launcher_widget`:

| Call | From | Meaning |
|---|---|---|
| `ready` | Dart | Dart listens. Kotlin answers with `attach`. |
| `attach` `{cover, background, ink}` | Kotlin | Kotlin listens, and still shows this from last time, or null. Dart answers with `show`. Taps may follow. |
| `show` `{title, artist, background, ink, cover, playing, waiting, canPlay}` | Dart | Draw this. `cover` is an address, or null. |
| `cover` `address` | Dart | Fetch it. Gives its pixels, at most 112 × 112, or null. |
| `tap` `play` / `pause` / `next` / `previous` / `open` | Kotlin | Done once it answers. |

Whichever side is there last starts the conversation: the engine may have been started
by `audio_service` alone, before Kotlin's side exists.

A new song keeps the last cover until its own is there, then gets it, or the drawn
cover's colours if there is none.

- [ ] Failing tests, code, passing tests, commit.

### 3. Opening the player

Files: `lib/app.dart`, `lib/config/dependencies.dart`, `lib/ui/player/player_actions.dart`;
tests `test/helpers/pump_app.dart`, `test/ui/player/player_requests_test.dart`.

Produces: `Dependencies.playerRequests → Stream<void>`, empty unless given.

Each request puts the player on top, unless it is there or nothing has been played. If
`canPlay` is false it says "That song isn't saved on this phone."

- [ ] Failing tests, code, passing tests, commit.

### 4. The widget itself

Files, under `android/app/src/main/`: `kotlin/…/AppEngine.kt`, `kotlin/…/MainActivity.kt`,
`kotlin/…/widget/{LauncherWidget,LauncherWidgetProvider,LauncherWidgetService,LauncherWidgetViews,Covers,Song}.kt`,
`res/layout/launcher_widget_{small,large}.xml`, `res/xml/launcher_widget.xml`, drawables,
strings, dimensions, `AndroidManifest.xml`; and `lib/main.dart`.

- `AppEngine.start(context)` starts or finds `audio_service`'s engine and registers
  `YouTubeStreams` and `LauncherWidget` on it, once per engine.
- `LauncherWidget.tap(button, onDone)` keeps taps until Dart has attached.
- `LauncherWidgetService` (type `mediaPlayback`) goes to the foreground, passes the tap
  on, and stops when it is done or after 30 seconds.
- Buttons start that service while paused, and send a broadcast while playing. Play
  opens the app when `canPlay` is false.
- Large from 130 dp high. The waiting button shows a spinner, or fades before Android
  12, where a widget can't colour one.
- The manifest locks the activity to portrait, so `main()` needn't wait for it.

No test harness exists for the Kotlin side, so check it with a throwaway one: what each
state draws, at both sizes, and where each button leads.

- [ ] Code, build, check, commit.

### 5. Documentation

Files: `README.md`, `PROJECT.md`.

- [ ] Update, run `flutter analyze` and `flutter test`, commit.
