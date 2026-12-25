import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../routing/routes.dart';
import '../core/theme/cover_palette.dart';
import '../core/theme/cover_theme.dart';
import '../core/theme/theme_context.dart';
import '../core/widgets/app_icon.dart';
import '../core/widgets/cover_art.dart';
import '../core/widgets/round_icon_button.dart';
import '../player/cubit/player_cubit.dart';
import '../player/player_actions.dart';

/// The current song, in its cover's colours. Opens the full player.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    // Not the position: that would rebuild this every second.
    final (track, playing, waiting) = context.select(
      (PlayerCubit cubit) =>
          (cubit.state.track, cubit.state.playing, cubit.state.waiting),
    );
    if (track == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: CoverTheme(
        style: track.cover,
        child: Builder(
          builder: (context) => Material(
            color: CoverPalette.of(track.cover).background,
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Open player',
                    child: InkWell(
                      onTap: () => context.push(Routes.player),
                      child: Row(
                        spacing: 8,
                        children: [
                          CoverArt(
                            style: track.cover,
                            size: 60,
                            showBackground: false,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.titleSmall!.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.bodySmall!.copyWith(
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                RoundIconButton(
                  icon: playing ? AppIcons.pause : AppIcons.play,
                  label: playing ? 'Pause' : 'Play',
                  onPressed: context.togglePlayback,
                  busy: waiting,
                  size: 48,
                  iconSize: 26,
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
