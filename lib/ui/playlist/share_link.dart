import '../../domain/models/playlist.dart';

/// Where a playlist is shared, without the `https://`.
///
/// `viber.example` is a reserved placeholder. Swap in the real domain once
/// there is a server behind it.
String shareLink(Playlist playlist) => 'viber.example/p/${playlist.id}';
