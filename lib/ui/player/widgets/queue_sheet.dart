import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/track_action_list.dart';
import '../cubit/player_cubit.dart';
import '../player_actions.dart';

Future<void> showQueueSheet(BuildContext context) => showAppSheet(
  context,
  title: 'Up next',
  builder: (_) => const _QueueSheet(),
);

class _QueueSheet extends StatelessWidget {
  const _QueueSheet();

  @override
  Widget build(BuildContext context) => BlocBuilder<PlayerCubit, PlayerState>(
    buildWhen: (before, after) => before.track != after.track,
    builder: (context, state) => TrackActionList(
      tracks: state.upNext,
      action: 'Play',
      onTap: (track) {
        context.playSong(track);
        Navigator.pop(context);
      },
    ),
  );
}
