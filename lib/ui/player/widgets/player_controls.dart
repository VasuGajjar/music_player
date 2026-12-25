import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/cover_style.dart';
import '../../core/theme/cover_palette.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/round_icon_button.dart';
import '../cubit/player_cubit.dart';
import '../player_actions.dart';

/// Previous, play or pause, and next.
class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final (playing, waiting, cover) = context.select(
      (PlayerCubit cubit) =>
          (cubit.state.playing, cubit.state.waiting, cubit.state.track?.cover),
    );
    final palette = CoverPalette.of(cover ?? CoverStyle.lanterns);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 28,
      children: [
        RoundIconButton(
          icon: AppIcons.previous,
          label: 'Previous song',
          size: 56,
          iconSize: 34,
          onPressed: cubit.previous,
        ),
        RoundIconButton(
          icon: playing ? AppIcons.pause : AppIcons.play,
          label: playing ? 'Pause' : 'Play',
          size: 76,
          iconSize: 36,
          background: palette.ink,
          foreground: palette.background,
          busy: waiting,
          onPressed: context.togglePlayback,
        ),
        RoundIconButton(
          icon: AppIcons.next,
          label: 'Next song',
          size: 56,
          iconSize: 34,
          onPressed: cubit.next,
        ),
      ],
    );
  }
}
