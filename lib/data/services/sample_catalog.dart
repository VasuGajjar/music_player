import '../../domain/models/artist.dart';
import '../../domain/models/cover_style.dart';
import '../../domain/models/download.dart';
import '../../domain/models/library.dart';
import '../../domain/models/mood.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/playlist.dart';
import '../../domain/models/session.dart';
import '../../domain/models/track.dart';

/// The made-up music the app runs on until real services are connected.
abstract final class SampleCatalog {
  static const paperLanterns = Track(
    id: 'paper-lanterns',
    title: 'Paper Lanterns',
    artist: 'Mira Vale',
    length: Duration(seconds: 214),
    mood: 'Slow',
    cover: CoverStyle.lanterns,
  );
  static const slowFerry = Track(
    id: 'slow-ferry',
    title: 'Slow Ferry',
    artist: 'Kite Theory',
    length: Duration(seconds: 187),
    mood: 'Slow',
    cover: CoverStyle.ferry,
  );
  static const monsoonRadio = Track(
    id: 'monsoon-radio',
    title: 'Monsoon Radio',
    artist: 'Arun and the Tides',
    length: Duration(seconds: 241),
    mood: 'Rain',
    cover: CoverStyle.radio,
  );
  static const secondStorey = Track(
    id: 'second-storey',
    title: 'Second Storey',
    artist: 'Halden',
    length: Duration(seconds: 198),
    mood: 'Night drive',
    cover: CoverStyle.storey,
  );
  static const saltOnTheWindow = Track(
    id: 'salt-on-the-window',
    title: 'Salt on the Window',
    artist: 'Ines Moreau',
    length: Duration(seconds: 226),
    mood: 'Rain',
    cover: CoverStyle.salt,
  );
  static const nightBus42 = Track(
    id: 'night-bus-42',
    title: 'Night Bus 42',
    artist: 'Paper Motel',
    length: Duration(seconds: 203),
    mood: 'Night drive',
    cover: CoverStyle.bus,
  );
  static const lowSun = Track(
    id: 'low-sun',
    title: 'Low Sun',
    artist: 'Mira Vale',
    length: Duration(seconds: 232),
    mood: 'Focus',
    cover: CoverStyle.sunset,
  );
  static const longWayRound = Track(
    id: 'long-way-round',
    title: 'Long Way Round',
    artist: 'Kite Theory',
    length: Duration(seconds: 254),
    mood: 'Kitchen',
    cover: CoverStyle.record,
  );

  static const tracks = [
    paperLanterns,
    slowFerry,
    monsoonRadio,
    secondStorey,
    saltOnTheWindow,
    nightBus42,
    lowSun,
    longWayRound,
  ];

  /// Not among [tracks]: only a search for videos finds them.
  static const videos = [
    Track(
      id: 'paper-lanterns-video',
      title: 'Paper Lanterns (Official Video)',
      artist: 'Mira Vale',
      length: Duration(seconds: 238),
      cover: CoverStyle.lanterns,
      isVideo: true,
    ),
    Track(
      id: 'tin-roof',
      title: 'Tin Roof',
      artist: 'Arun and the Tides',
      length: Duration(seconds: 176),
      cover: CoverStyle.radio,
      isVideo: true,
    ),
  ];

  static const artists = [
    Artist(
      id: 'mira-vale',
      name: 'Mira Vale',
      description: '1.2M monthly audience',
    ),
    Artist(
      id: 'kite-theory',
      name: 'Kite Theory',
      description: '640K monthly audience',
    ),
    Artist(
      id: 'arun-and-the-tides',
      name: 'Arun and the Tides',
      description: '2.1M monthly audience',
    ),
    Artist(id: 'halden', name: 'Halden', description: '18.4K monthly audience'),
    Artist(
      id: 'ines-moreau',
      name: 'Ines Moreau',
      description: '310K monthly audience',
    ),
    Artist(
      id: 'paper-motel',
      name: 'Paper Motel',
      description: '92K subscribers',
    ),
  ];

  static final newReleases = [
    for (final track in const [
      saltOnTheWindow,
      monsoonRadio,
      slowFerry,
      longWayRound,
    ])
      Playlist(
        id: 'single-${track.id}',
        name: track.title,
        description: 'Single • ${track.artist}',
        cover: track.cover,
        source: PlaylistSource.youtubeMusic,
        entries: [PlaylistEntry(track: track)],
      ),
  ];
  static const recentlyPlayed = [
    nightBus42,
    paperLanterns,
    monsoonRadio,
    lowSun,
  ];
  static const popular = [monsoonRadio, lowSun, slowFerry, saltOnTheWindow];

  static const moods = [
    Mood(id: 'night-drive', name: 'Night drive', cover: CoverStyle.storey),
    Mood(id: 'kitchen', name: 'Kitchen', cover: CoverStyle.record),
    Mood(id: 'rain', name: 'Rain', cover: CoverStyle.salt),
    Mood(id: 'focus', name: 'Focus', cover: CoverStyle.sunset),
  ];

  static const curatedPlaylists = [
    Playlist(
      id: 'yt-monsoon-evenings',
      name: 'Monsoon evenings',
      cover: CoverStyle.radio,
      source: PlaylistSource.youtubeMusic,
      entries: [
        PlaylistEntry(track: monsoonRadio),
        PlaylistEntry(track: saltOnTheWindow),
        PlaylistEntry(track: paperLanterns),
        PlaylistEntry(track: slowFerry),
      ],
    ),
    Playlist(
      id: 'yt-late-night-indie',
      name: 'Late night indie',
      cover: CoverStyle.storey,
      source: PlaylistSource.youtubeMusic,
      entries: [
        PlaylistEntry(track: secondStorey),
        PlaylistEntry(track: nightBus42),
        PlaylistEntry(track: longWayRound),
        PlaylistEntry(track: slowFerry),
        PlaylistEntry(track: lowSun),
      ],
    ),
    Playlist(
      id: 'yt-slow-mornings',
      name: 'Slow mornings',
      cover: CoverStyle.ferry,
      source: PlaylistSource.youtubeMusic,
      entries: [
        PlaylistEntry(track: slowFerry),
        PlaylistEntry(track: paperLanterns),
        PlaylistEntry(track: lowSun),
      ],
    ),
  ];

  static final library = Library(
    own: const [
      Playlist(
        id: 'late-drive',
        name: 'Late drive',
        cover: CoverStyle.bus,
        entries: [
          PlaylistEntry(track: nightBus42, addedBy: 'Riya'),
          PlaylistEntry(track: secondStorey, addedBy: 'Dev'),
          PlaylistEntry(track: monsoonRadio, addedBy: 'you'),
          PlaylistEntry(track: longWayRound, addedBy: 'Riya'),
          PlaylistEntry(track: paperLanterns, addedBy: 'Dev'),
        ],
        members: [
          Member(name: 'Riya', kind: MemberKind.signedIn),
          Member(name: 'Dev', kind: MemberKind.guest),
        ],
      ),
      Playlist(
        id: 'kitchen-sunday',
        name: 'Kitchen Sunday',
        cover: CoverStyle.record,
        entries: [
          PlaylistEntry(track: longWayRound),
          PlaylistEntry(track: slowFerry),
          PlaylistEntry(track: saltOnTheWindow),
        ],
      ),
      Playlist(
        id: 'focus-no-words',
        name: 'Focus, no words',
        cover: CoverStyle.sunset,
        entries: [
          PlaylistEntry(track: lowSun),
          PlaylistEntry(track: slowFerry),
          PlaylistEntry(track: paperLanterns),
        ],
      ),
    ],
    likedTrackIds: {paperLanterns.id},
  );

  static const downloads = [
    Download(track: paperLanterns, percent: 100, megabytes: 7),
    Download(track: slowFerry, percent: 60, megabytes: 7),
    Download(track: secondStorey, percent: 100, megabytes: 7),
    Download(track: nightBus42, percent: 100, megabytes: 7),
    Download(track: longWayRound, percent: 100, megabytes: 7),
  ];

  static const playback = PlaybackState(
    track: saltOnTheWindow,
    position: Duration(seconds: 72),
    queue: [
      nightBus42,
      secondStorey,
      monsoonRadio,
      longWayRound,
      paperLanterns,
      saltOnTheWindow,
      slowFerry,
      lowSun,
    ],
  );

  static const session = Session(displayName: 'Vasu');
}
