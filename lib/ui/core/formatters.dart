import '../../domain/models/playlist.dart';

/// `1:12`, or `1:02:05` past an hour.
String formatDuration(Duration duration) {
  String two(int n) => n.toString().padLeft(2, '0');
  final seconds = two(duration.inSeconds % 60);
  return duration.inHours > 0
      ? '${duration.inHours}:${two(duration.inMinutes % 60)}:$seconds'
      : '${duration.inMinutes}:$seconds';
}

String songCount(int count) => count == 1 ? '1 song' : '$count songs';

/// `5 songs, with Riya and Dev`, `4 songs, by YouTube Music`, or
/// `8 songs, Album • Daft Punk`.
String playlistSubtitle(Playlist playlist) => [
  songCount(playlist.entries.length),
  if (!playlist.isOwn)
    playlist.description.isEmpty ? 'by YouTube Music' : playlist.description,
  if (playlist.members.isNotEmpty)
    'with ${_joinNames([for (final m in playlist.members) m.name])}',
].join(', ');

String _joinNames(List<String> names) => names.length == 1
    ? names.single
    : '${names.take(names.length - 1).join(', ')} and ${names.last}';

String storageUsed(int megabytes) => '$megabytes MB on this phone';
