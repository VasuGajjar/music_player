# Home screen widget: design

**Why:** playing, pausing and skipping took opening the app or pulling down the
notifications. After Rejoy was closed there was nothing left to press at all, as it
forgot what it had been playing.

## What it does

One widget for Android's home screen, in the colours of the song's cover like the
mini player. It can be resized, and gets the larger layout from two rows up:

```
┌──────────────────────────┐   ┌──────────────────────────┐
│ ▓▓▓ Paper Lanterns  ▶  ⏭ │   │ ▓▓▓▓▓▓  Paper Lanterns   │
│ ▓▓▓ Mira Vale            │   │ ▓▓▓▓▓▓  Mira Vale        │
└──────────────────────────┘   │ ▓▓▓▓▓▓   ⏮    ▶    ⏭    │
                               └──────────────────────────┘
```

- **Tapping the song** opens the player. **The buttons** work without opening the app.
- **After Rejoy was closed, or the phone restarted,** it still shows the last song.
  Play goes on from about where it stopped, with the same queue. The app itself also
  opens with that song in the mini player, paused.
- **Before anything has played** it says "Pick something to play", and opens the app.
- **In offline mode, with a song that isn't saved,** Play opens the app, which says so.
- The song and queue stay on the phone. They are never sent to an account.

## Not included

A progress bar, a like button, playlists to start from, and iOS.

## Approaches

What it should do while nothing plays:

1. **Pick up where it left off (chosen).** The app has to remember the song and queue,
   and start without a screen.
2. Only open the app. Far less work, but useless most of the time.
3. Offer playlists. A way to start music, not to control it.

How it is made:

1. **An Android widget of our own, told what to show by Dart (chosen).** Android draws
   widgets itself, from layouts, so this part is Kotlin either way.
2. The `home_widget` package. It runs what is tapped in a second copy of the app's
   code, which can't reach the player.
3. Jetpack Glance. Adds Compose to the app for two small layouts.

## Decisions

- Presses don't go through `audio_service`: it drops whatever arrives before the app
  has started. The widget keeps them until then.
- A paused app may be gone at any moment, and Android hardly lets apps start in the
  background. A foreground service may, when someone taps a widget, so that is what
  the buttons start while paused. While playing, the app is certainly there, and a
  broadcast is enough.
- Kotlin fetches the cover, as Flutter may not be able to draw while it has no screen.
  Dart picks the colours from it, the same way as for the mini player.
- `main()` no longer waits for the orientation to be set. Without a screen that never
  ends.
- The place in the song is kept every 30 seconds, and when it is paused. Being killed
  in between costs that much at most.
- Skipping while paused stays paused, as in the app and on the lock screen.
