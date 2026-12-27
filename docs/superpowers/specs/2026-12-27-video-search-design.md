# Official music videos in search: design

**Why:** some songs are on YouTube Music only as a music video, such as "Iraaday" by
Abdul Hannan & Rovalio. Search asked for songs only, so they seemed not to exist.
Videos must not spoil the app, though: most of what a search for them finds is
somebody's upload.

## What it does

- Search has a fourth tab, Videos. Songs stay the default and don't change.
- Its rows work like songs: play, queue, save, add to a playlist. Playlists already
  list videos below the songs.
- Like the other tabs, it needs a query and is gone while offline.

## What gets in

1. Only what YouTube Music labels as an artist's own video (`OMV`). Not anybody's
   uploads (`UGC`), podcasts, or uploads by music channels
   (`OFFICIAL_SOURCE_MUSIC`, mostly covers and long mixes).
2. At most 15 minutes, and with a length. Hour-long loops are labelled official at
   times, and live streams have no length.
3. The same title by the same artist once.

Of about 20 results each, this left 3 for "iraaday", 4 for "arijit singh", 4 for
"blinding lights" and none for "lofi study".

## Approaches

1. **A tab of its own (chosen).** Nothing changes for who wants songs. The catch: a
   search for songs doesn't tell that there is a video.
2. YouTube Music's top result above the songs, if it is an official video. Finds
   "Iraaday" without looking for it, but mixes videos into the songs.
3. A few videos below the songs. Out of sight below 20 songs, and there for every
   artist's name.

## Decisions

- Official covers stay in, such as KIDZ BOP's "Blinding Lights". Telling them by their
  titles would also drop good ones.
- A song that exists only as uploads still can't be found.
- `Track` doesn't change: uploads are left out while reading the answer, as nothing
  later needs to tell them apart.

## Not included

The picture (Rejoy plays the sound), videos on artist pages, and a hint among the songs.
