# Setup

## Running the app

Install [Flutter](https://docs.flutter.dev/get-started/install), connect an
Android phone or start an emulator, then:

```bash
flutter run
```

Releases are built with the Flutter version in `.github/workflows/release.yml`.

## Accounts

Accounts are kept by a [Firebase](https://firebase.google.com) project of your
own. Without one the app works too, but doesn't offer to sign in.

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

## Releasing

Merge the changes into `master`, then push a tag. GitHub tests the app, builds it
and publishes the APKs as a
[release](https://github.com/VasuGajjar/music_player/releases):

```bash
git switch master
git pull
git tag v1.1.0
git push origin v1.1.0
```

The tag is the version people see, so the one in `pubspec.yaml` doesn't matter
here. A tag on a commit that isn't in `master` stops with an error. Push no more
than three tags at a time: GitHub ignores them all otherwise.
`.github/workflows/release.yml` has the steps.

It signs with the key from [Building a release](#building-a-release), and stops
if there is none. Hand it over once, as secrets of the repository. The second
command asks for the password:

```bash
base64 -w0 ~/rejoy.jks | gh secret set ANDROID_KEYSTORE
gh secret set ANDROID_KEYSTORE_PASSWORD
```

To release with accounts, add the two values in `firebase_project.json`. Without
them the app is released without:

```bash
gh secret set FIREBASE_PROJECT_ID
gh secret set FIREBASE_API_KEY
```

Each release has an APK for each kind of processor, and `rejoy-universal.apk`, which
is larger but runs on all of them. The newest ones are always at the same address:

- For most phones:
  `https://github.com/VasuGajjar/music_player/releases/latest/download/rejoy-arm64-v8a.apk`
- For every phone:
  `https://github.com/VasuGajjar/music_player/releases/latest/download/rejoy-universal.apk`

The universal one has the same build number as the one for `arm64-v8a`, so those phones
can switch between the two. Android only lets others switch to an APK with a higher
number: from `armeabi-v7a` to the universal one, but not back, and not from `x86_64`.
