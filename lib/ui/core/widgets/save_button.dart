import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../downloads/download_actions.dart';
import '../downloads/downloads_cubit.dart';
import '../theme/theme_context.dart';
import 'app_icon.dart';

/// Saves a song to the phone, shows its progress, and removes it again.
class SaveButton extends StatelessWidget {
  const SaveButton({required this.track, super.key});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final (percent, hasFailed) = context.select(
      (DownloadsCubit cubit) =>
          (cubit.state.percentOf(track), cubit.state.hasFailed(track)),
    );
    return IconButton(
      onPressed: () => context.toggleSaved(track),
      tooltip: percent == null || hasFailed
          ? 'Save ${track.title} to phone'
          : 'Remove ${track.title} from phone',
      style: IconButton.styleFrom(
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: SizedBox.square(
        dimension: 22,
        child: switch (percent) {
          _ when hasFailed => AppIcon(
            AppIcons.save,
            size: 22,
            color: context.colors.error,
          ),
          null => AppIcon(
            AppIcons.save,
            size: 22,
            color: context.colors.onSurfaceVariant,
          ),
          >= 100 => const _SavedBadge(),
          _ => _ProgressRing(percent: percent),
        },
      ),
    );
  }
}

class _SavedBadge extends StatelessWidget {
  const _SavedBadge();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Container(
        width: 18.5,
        height: 18.5,
        decoration: BoxDecoration(
          color: context.colors.primary,
          shape: BoxShape.circle,
        ),
      ),
      AppIcon(AppIcons.savedArrow, size: 22, color: context.colors.onPrimary),
    ],
  );
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: 16.5,
      child: CircularProgressIndicator(
        value: percent / 100,
        strokeWidth: 2.3,
        backgroundColor: context.appColors.progressTrack,
      ),
    ),
  );
}
