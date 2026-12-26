# Shuffle, looping and removing from the queue: design

**Why:** the player only played a queue in order and started it over forever.
There was no way to mix it, repeat one song, let it end, or take a song out.

## What it does

- **Shuffle:** on, the current song plays on and the rest of the queue is mixed
  behind it. Off, the original order comes back. It stays on for later queues,
  where the song that was tapped still comes first. "Play playlist" starts with any
  song.
- **Loop:** each tap goes from the queue (as before, and the default) to this song,
  to off. When off, playback stops after the last song and Up next only lists what
  is still to come.
- **Removing:** swipe a song left in Up next. The playlist it came from doesn't
  change.
- Shuffle and loop are remembered on the phone. The queue still isn't.

## Not included

Shuffle and loop on the lock screen or in a car, undo after removing a song, and a
shuffle button on playlist pages.

## Approaches

1. **Reorder the queue, and keep its original order aside (chosen).** Up next goes
   on showing exactly what will play, so dragging, Previous and loading the next song
   ahead work as they did.
2. Pick a random song each time. Less code, but Up next would be wrong and nothing
   could be loaded ahead.
3. `just_audio`'s own shuffle and loop. It only ever holds one song here: the queue
   lives in `PlaybackRepository`.

## Decisions

- Next and Previous always go round, also when loop is off, so a queue that ended
  can be started again. Only what plays by itself stops.
- A song that won't play is skipped even while it loops.
- Drags made while shuffled are gone once shuffle is turned off. Songs added or
  removed in the meantime stay added or removed.
- The two modes have a file of their own instead of being settings: search asks
  YouTube Music again whenever a setting changes.
- A swiped row is only removed once it has slid away. If the music moves on before
  that, it is removed all the same.
