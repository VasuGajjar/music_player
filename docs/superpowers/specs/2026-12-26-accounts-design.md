# Accounts and synced playlists: design

**Why:** playlists only exist on one phone. Losing or replacing it loses them.

## What it does

- **Settings** shows the sign-in card: email and password, creating an account,
  "Forgot password?", signing out, and deleting the account.
- **Signed in,** playlists (the user's own and added ones) and likes are the same
  on every phone. The card says whether they are up to date.
- **Signed out,** everything works as before. Signing out leaves the playlists on
  the phone and stops syncing.
- **Playlists** can be renamed and deleted, and songs taken off them.

## Not included

Sharing with friends (its buttons stay hidden), signing in with Google, live
updates while the app is open, and syncing history, settings or saved songs.

## Approaches

1. **Firebase over plain HTTPS (chosen).** Firebase documents REST interfaces for
   both sign-in and its database, and its access rules apply to them. No new
   libraries. It has no live updates and no offline copy, but the app already
   keeps its own.
2. Firebase's Flutter packages. Less code and live updates, but `firebase-auth`
   and Play services are closed source, and the app is under the GPL because of
   NewPipeExtractor. An APK with both could not be passed on.
3. A free-software backend such as PocketBase. No conflict, but the user asked
   for Firebase, and it would need a server to look after.

## Decisions

- **The phone comes first.** Every change is saved here, then synced: on start,
  on coming back to the app, on signing in, on getting a connection, and two
  seconds after a change. Offline mode counts as having no connection.
- **Three-way merge.** The phone remembers what the account held after the last
  sync. Against that, a missing playlist was deleted and an unknown one is new.
  Songs added on two phones are both kept. A playlist deleted on one phone and
  changed on the other is kept.
- **First sign-in on a phone** combines. Two different playlists with one id both
  stay; the phone's gets a new id.
- **Nothing is deleted on doubt.** An account that holds nothing at all, or a
  phone whose library file was lost, never counts as "everything was deleted".
- **One writer at a time.** Each save is atomic and refused if the account changed
  in between. It is then merged again.
- **A playlist too long for one document** (1 MiB, over 2,000 songs) stays on the
  phone, and the card says so.
- **Access:** each account reads and changes only its own data
  (`firebase/firestore.rules`).
- **Credentials:** the password is never stored. The refresh token is kept in the
  app's private folder and left out of Android's backups.
- **The Firebase project belongs to whoever builds the app.** Its id and key come
  from `firebase_project.json`, which git ignores. Without it the app has no
  accounts, as before.
- **Risk:** the app breaks YouTube's terms, and Google may close the project.
  Playlists stay on the phones if it does.
