<p align="center">
  <img src="docs/images/banner.png" alt="Rejoy: the music player, reimagined. No ads, no tracking, no account needed." width="100%">
</p>

<p align="center">
  <a href="#installing"><img src="https://img.shields.io/badge/Android-7.0%2B-F2B441?style=flat-square&labelColor=12110F" alt="Android 7.0 or newer"></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/built_with-Flutter-FE8A2C?style=flat-square&labelColor=12110F" alt="Built with Flutter"></a>
  <a href="#privacy"><img src="https://img.shields.io/badge/ads-none-FE593C?style=flat-square&labelColor=12110F" alt="Ads: none"></a>
  <a href="#privacy"><img src="https://img.shields.io/badge/trackers-none-F7364E?style=flat-square&labelColor=12110F" alt="Trackers: none"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/licence-GPL--3.0-EB1D60?style=flat-square&labelColor=12110F" alt="Licence: GPL 3.0"></a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#installing">Installing</a> ·
  <a href="#building-it-yourself">Building</a> ·
  <a href="#contributing">Contributing</a>
</p>

Rejoy is a music player for Android that puts the joy back into listening. Open it
and press play: no ads between songs, no account to make first, and no tracking
built in. It plays from YouTube Music, and it is free software.

## Features

**Find something to play**

- New releases, moods and playlists to browse
- Search for songs, artists and playlists
- Songs come first. Official music videos have a tab of their own in search, without
  anybody's uploads, and sit below the songs in playlists
- Artist pages with top songs, albums, playlists and similar artists. Tap the name
  in the player to open one

**Listen without interruptions**

- A player that takes on the colours of each cover
- Plays in the background, with controls on the lock screen and on your headphones
- A widget for the home screen, in the colours of the cover. It goes on with the last
  song even after you closed the app
- A queue you can drag into order. Swipe a song right to add it, and left in Up next
  to take it out
- Shuffle, and looping for the queue or a single song
- Loads the next song ahead, and picks up where it was when a connection drops

**Take it with you**

- Save a song with a swipe to the left, or a whole playlist with one tap
- Offline mode, which only plays what is on the phone
- Downloads wait for Wi-Fi, unless you say otherwise

**Make it yours**

- Playlists of your own, with suggestions for songs that fit
- Likes, and the songs you played recently
- An optional account, for the same playlists and likes on all your phones

## Screenshots

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/images/home.png" alt="Home: your playlists, new releases and playlists to browse"><br><b>Home</b></td>
    <td align="center" width="25%"><img src="docs/images/player.png" alt="Player: a song playing, in the yellow of its cover"><br><b>Player</b></td>
    <td align="center" width="25%"><img src="docs/images/search.png" alt="Search: moods, and popular songs"><br><b>Search</b></td>
    <td align="center" width="25%"><img src="docs/images/artist.png" alt="Artist: top songs, playlists and similar artists"><br><b>Artist</b></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="docs/images/playlist.png" alt="Playlist: its songs, with buttons to save, add, edit and play"><br><b>Playlist</b></td>
    <td align="center" width="25%"><img src="docs/images/queue.png" alt="Up next: the queue, with handles to drag songs by"><br><b>Queue</b></td>
    <td align="center" width="25%"><img src="docs/images/saved.png" alt="Saved on phone: songs ready to play offline"><br><b>Offline</b></td>
    <td align="center" width="25%"><img src="docs/images/settings.png" alt="Settings: offline mode, Wi-Fi only and storage used"><br><b>Settings</b></td>
  </tr>
</table>

<p align="center"><sub>The real app, playing made-up songs by made-up artists.</sub></p>

## Privacy

Rejoy has no ads, no analytics, no crash reports and no trackers. It tells its
makers nothing about you or what you play.

| What | Where it goes |
|---|---|
| Playlists, likes, history, the queue, settings and saved songs | They stay on your phone. Android's own backup may keep a copy, if you have it switched on. |
| What you search for, open and play | To YouTube, which the music comes from. Rejoy asks as a visitor who isn't signed in. Like any website, YouTube sees your IP address. |
| Your email address, password, playlists and likes | To Firebase, Google's service for accounts, and only if you make one. Your history is never sent. Deleting the account, in the settings, erases them. |

You don't have to take our word for it: all of the code is here.

## Installing

Rejoy needs Android 7.0 or newer.

1. Download the newest APK from the
   [releases](https://github.com/VasuGajjar/music_player/releases). Most phones
   need `rejoy-arm64-v8a.apk`. Older ones with a 32-bit processor need
   `rejoy-armeabi-v7a.apk`. If you aren't sure, `rejoy-universal.apk` runs on all of
   them, but is almost three times as large.
2. Open it on your phone. Android asks once whether your browser may install apps.

Rejoy doesn't update itself. To hear about new versions, choose Watch, Custom,
Releases at the top of this page.

## Building it yourself

With [Flutter](https://docs.flutter.dev/get-started/install) installed and a phone
connected:

```bash
git clone https://github.com/VasuGajjar/music_player.git
cd music_player
flutter run
```

| Guide | What it covers |
|---|---|
| [Setup](SETUP.md) | Running the app, switching on accounts, building and releasing |
| [Project](PROJECT.md) | How the code is arranged, and where the music comes from |
| [Contributing](CONTRIBUTING.md) | Running the tests, and fixing the music when it stops |

## Contributing

Found a bug, or missing something?
[Open an issue](https://github.com/VasuGajjar/music_player/issues). To change the
code, start with [Contributing](CONTRIBUTING.md).

## Thanks to

- [NewPipeExtractor](https://github.com/TeamNewPipe/NewPipeExtractor), which finds
  the sound
- [Flutter](https://flutter.dev), [just_audio](https://pub.dev/packages/just_audio)
  and [audio_service](https://pub.dev/packages/audio_service), which the app is
  built on
- [Schibsted Grotesk](https://github.com/schibsted/schibsted-grotesk), the typeface

## Licence

[GNU General Public License 3.0](LICENSE), as NewPipeExtractor requires. You may
use, study, share and change Rejoy. Whoever you give the app to may ask for its
source code.

The font is under the [SIL Open Font License](assets/fonts/OFL.txt). Other
libraries are listed in the app under Settings, Licences.

Rejoy is not affiliated with YouTube or Google. Using YouTube this way is against
its terms of service.
