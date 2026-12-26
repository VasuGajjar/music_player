import '../../domain/models/playlist.dart';
import '../../domain/models/sync_state.dart';
import '../../domain/models/track.dart';

/// `1:12`, or `1:02:05` past an hour.
String formatDuration(Duration duration) {
  String two(int n) => n.toString().padLeft(2, '0');
  final seconds = two(duration.inSeconds % 60);
  return duration.inHours > 0
      ? '${duration.inHours}:${two(duration.inMinutes % 60)}:$seconds'
      : '${duration.inMinutes}:$seconds';
}

String songCount(int count) => count == 1 ? '1 song' : '$count songs';

/// `12 songs`, or `12 songs and 3 videos`.
String trackCount(List<Track> tracks) {
  final videos = tracks.where((t) => t.isVideo).length;
  final songs = songCount(tracks.length - videos);
  return switch (videos) {
    0 => songs,
    1 => '$songs and 1 video',
    _ => '$songs and $videos videos',
  };
}

/// `5 songs, with Riya and Dev`, `4 songs, by YouTube Music`, or
/// `8 songs, Album • Daft Punk`.
String playlistSubtitle(Playlist playlist) => [
  trackCount(playlist.tracks),
  if (!playlist.isOwn)
    playlist.description.isEmpty ? 'by YouTube Music' : playlist.description,
  if (playlist.members.isNotEmpty)
    'with ${_joinNames([for (final m in playlist.members) m.name])}',
].join(', ');

/// How syncing is going, for who is signed in.
String syncMessage(SyncState sync) => switch (sync) {
  SyncState(status: SyncStatus.syncing || SyncStatus.off) => 'Syncing…',
  SyncState(status: SyncStatus.waiting) => "Syncs once you're back online.",
  SyncState(status: SyncStatus.failed) =>
    "Couldn't sync. Rejoy will try again.",
  SyncState(tooLong: []) => 'Your playlists are up to date.',
  SyncState(tooLong: [final name]) =>
    '$name is too long to sync, so it stays on this phone.',
  SyncState(tooLong: final names) =>
    '${_joinNames(names)} are too long to sync, so they stay on this phone.',
};

String _joinNames(List<String> names) => names.length == 1
    ? names.single
    : '${names.take(names.length - 1).join(', ')} and ${names.last}';

String storageUsed(int megabytes) => '$megabytes MB on this phone';
