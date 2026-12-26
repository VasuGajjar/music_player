import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../formatters.dart';
import 'shelf.dart';

/// A [Shelf] of playlists or albums that open when tapped.
class PlaylistsShelf extends StatelessWidget {
  const PlaylistsShelf({
    required this.title,
    required this.playlists,
    required this.under,
    super.key,
  });

  final String title;
  final List<Playlist> playlists;

  /// The address of the page this is on, or of its tab. See [Routes.playlist].
  final String under;

  @override
  Widget build(BuildContext context) => Shelf(
    title: title,
    items: [
      for (final playlist in playlists)
        ShelfItem(
          cover: playlist.cover,
          artworkUrl: playlist.artworkUrl,
          title: playlist.name,
          subtitle: playlist.description.isEmpty
              ? songCount(playlist.entries.length)
              : playlist.description,
          // Pushed, so Back returns here however this page was reached.
          onTap: () => context.push(Routes.playlist(playlist.id, under: under)),
        ),
    ],
  );
}
