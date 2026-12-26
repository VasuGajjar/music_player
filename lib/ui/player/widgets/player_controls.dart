import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/loop_mode.dart';
import '../../core/theme/cover_theme.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/round_icon_button.dart';
import '../cubit/player_cubit.dart';
import '../player_actions.dart';

/// Shuffle, previous, play or pause, next, and loop.
class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    final (playing, waiting, shuffle, loop) = context.select(
      (PlayerCubit cubit) => (
        cubit.state.playing,
        cubit.state.waiting,
        cubit.state.shuffle,
        cubit.state.loop,
      ),
    );
    final palette = CoverTheme.of(context);
    // Together they just fit a phone 320 px wide.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ModeButton(
          icon: AppIcons.shuffle,
          label: 'Shuffle',
          isOn: shuffle,
          onPressed: cubit.toggleShuffle,
        ),
        RoundIconButton(
          icon: AppIcons.previous,
          label: 'Previous song',
          size: 52,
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
          size: 52,
          iconSize: 34,
          onPressed: cubit.next,
        ),
        _ModeButton(
          icon: loop == LoopMode.song ? AppIcons.loopSong : AppIcons.loop,
          label: switch (loop) {
            LoopMode.queue => 'Loop: queue',
            LoopMode.song => 'Loop: this song',
            LoopMode.off => 'Loop: off',
          },
          isOn: loop != LoopMode.off,
          onPressed: cubit.changeLoop,
        ),
      ],
    );
  }
}

/// Changes how the queue plays. Sits on a tinted circle while it's on.
class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.label,
    required this.isOn,
    required this.onPressed,
  });

  final AppIcons icon;
  final String label;
  final bool isOn;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RoundIconButton(
    icon: icon,
    label: label,
    selected: isOn,
    iconSize: 24,
    background: isOn
        ? CoverTheme.of(context).ink.withValues(alpha: 0.16)
        : null,
    onPressed: onPressed,
  );
}
