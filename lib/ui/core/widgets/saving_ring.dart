import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../downloads/download_actions.dart';
import '../downloads/downloads_cubit.dart';
import '../theme/theme_context.dart';

/// How far along saving a song is; tap to call it off. Takes no space unless
/// the song is being saved.
class SavingRing extends StatelessWidget {
  const SavingRing({required this.track, super.key});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final (percent, hasFailed) = context.select(
      (DownloadsCubit cubit) =>
          (cubit.state.percentOf(track), cubit.state.hasFailed(track)),
    );
    if (percent == null || percent >= 100 || hasFailed) {
      return const SizedBox.shrink();
    }
    return IconButton(
      onPressed: () => context.toggleSaved(track),
      tooltip: 'Stop saving ${track.title}',
      style: IconButton.styleFrom(
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: SizedBox.square(
        dimension: 16.5,
        child: CircularProgressIndicator(
          value: percent / 100,
          strokeWidth: 2.3,
          backgroundColor: context.appColors.progressTrack,
        ),
      ),
    );
  }
}
