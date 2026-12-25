import 'package:flutter/material.dart';

import '../../../domain/models/playlist.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/page_back_button.dart';

class PlaylistHeader extends StatelessWidget {
  const PlaylistHeader({required this.playlist, super.key});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 18,
    children: [
      const PageBackButton(),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 16,
        children: [
          CoverArt(
            style: playlist.cover,
            artworkUrl: playlist.artworkUrl,
            size: 132,
            radius: 8,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    playlist.name,
                    style: context.text.headlineMedium!.copyWith(height: 1.1),
                  ),
                ),
                Text(playlistSubtitle(playlist), style: context.text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}
