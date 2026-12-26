import '../../domain/models/playlist.dart';

/// Where a playlist is shared, without the `https://`.
///
/// `rejoy.example` is a reserved placeholder. Swap in the real domain once
/// there is a server behind it.
String shareLink(Playlist playlist) => 'rejoy.example/p/${playlist.id}';
