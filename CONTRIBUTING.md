# Contributing

[Setup](SETUP.md) gets the app running. [Project](PROJECT.md) explains how the
code is arranged, and which part may use which.

## Tests

GitHub tests and builds every pull request into `master`, without publishing
anything. These have to pass, there and for a release:

```bash
flutter analyze
flutter test
```

Widget tests run the whole app on sample data, so there is nothing to mock. Tests
of accounts use `FakeFirebase`. To check that the real one answers the same way,
and that the rules keep accounts apart, run its emulators (this needs Java 25):

```bash
firebase emulators:exec --project demo-rejoy "flutter test --tags firebase --run-skipped"
```

## When the music stops

It will, now and then: the app gets its music in
[two unofficial ways](PROJECT.md#where-the-music-comes-from), and YouTube changes
things without notice.

1. Find out which of the two broke:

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
