import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/round_icon_button.dart';

class PlaylistHeader extends StatelessWidget {
  const PlaylistHeader({required this.playlist, super.key});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 18,
    children: [
      Transform.translate(
        offset: const Offset(-10, 0),
        child: RoundIconButton(
          icon: AppIcons.back,
          label: 'Back to library',
          iconSize: 24,
          onPressed: () => context.go(Routes.library),
        ),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 16,
        children: [
          CoverArt(style: playlist.cover, size: 132, radius: 8),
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
