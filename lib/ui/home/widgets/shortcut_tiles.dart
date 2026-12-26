import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/cover_style.dart';
import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/two_column_grid.dart';

/// Quick ways into saved songs and the user's newest playlists.
class ShortcutTiles extends StatelessWidget {
  const ShortcutTiles({required this.playlists, super.key});

  final List<Playlist> playlists;

  @override
  Widget build(BuildContext context) => TwoColumnGrid(
    gap: 8,
    children: [
      _Tile(
        cover: CoverStyle.lanterns,
        name: 'Saved on phone',
        onTap: () => context.go(Routes.saved),
      ),
      for (final playlist in playlists)
        _Tile(
          cover: playlist.cover,
          artworkUrl: playlist.artworkUrl,
          name: playlist.name,
          onTap: () =>
              context.go(Routes.playlist(playlist.id, under: Routes.home)),
        ),
    ],
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.cover,
    required this.name,
    required this.onTap,
    this.artworkUrl,
  });

  final CoverStyle cover;
  final String? artworkUrl;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainer,
    borderRadius: BorderRadius.circular(6),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Row(
        spacing: 10,
        children: [
          CoverArt(style: cover, artworkUrl: artworkUrl, size: 56),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium!.copyWith(height: 1.2),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
