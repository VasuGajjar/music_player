# Artists: design

**Why:** hearing one good song should lead to the rest of that artist's music.
Until now an artist was only a name under a song.

## What it does

- **Player:** tapping the artist's name in the full-screen player closes the
  player and opens the profile on the tab underneath. With several artists, a
  sheet asks which one. Song lists don't change: a tap there still plays.
- **Profile:** photo, name, audience; a play button; five top songs with "Show
  all" for the full ranked list (an ordinary playlist page); then albums, singles
  & EPs, playlists they are featured on, playlists of their own, and similar
  artists.
- **Search:** "Artists" beside Songs and Playlists.
- **Back** leads to the page before, however many artists deep.

## Not included

Music videos and live performances (the app is songs only), following artists,
and albums beyond the ten or so that a profile page holds.

## Approaches

1. **Use YouTube Music's own artist page (chosen).** One request, ranked by
   real popularity, and every song already links to its artists.
2. Build a profile from a song search for the name. No new parsing, but it mixes
   up artists, has no order and no albums.

## Decisions

- Songs saved before this only know a name. It is looked up when tapped, and only
  an exact match opens. No match: a message, and the player stays.
- Offline, tapping the name says to go online.
- Play queues the full top songs list, or the five shown if that can't be had.
