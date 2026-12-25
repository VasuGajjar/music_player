import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/screen_scroll_view.dart';

class PlaylistRow extends StatelessWidget {
  const PlaylistRow({required this.playlist, super.key});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.go(Routes.playlist(playlist.id)),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.screenInset,
        vertical: 6,
      ),
      child: Row(
        spacing: 14,
        children: [
          CoverArt(
            style: playlist.cover,
            artworkUrl: playlist.artworkUrl,
            size: 64,
            radius: 6,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  playlist.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium,
                ),
                Text(
                  playlistSubtitle(playlist),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
