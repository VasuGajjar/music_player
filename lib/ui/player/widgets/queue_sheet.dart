import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/action_row.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/swipe_actions.dart';
import '../cubit/player_cubit.dart';
import '../player_actions.dart';

Future<void> showQueueSheet(BuildContext context) => showAppSliverSheet(
  context,
  title: 'Up next',
  // So that what a swipe reveals starts at the edge.
  fullWidth: true,
  builder: (_) => const _Queue(),
);

/// What plays next, in order. Tap a song to play it now. Drag it by its handle,
/// or after a long press, to change the order. Swipe it left to take it out.
class _Queue extends StatelessWidget {
  const _Queue();

  @override
  Widget build(BuildContext context) => BlocBuilder<PlayerCubit, PlayerState>(
    buildWhen: (before, after) =>
        before.track != after.track ||
        before.playback.queue != after.playback.queue,
    builder: (context, state) {
      final upNext = state.upNext;
      if (upNext.isEmpty) return const _NothingQueued();
      return SliverReorderableList(
        // Another song shifts the whole list, so call off any drag. It would
        // drop the wrong one.
        key: ValueKey(state.track?.id),
        itemCount: upNext.length,
        onReorderItem: context.read<PlayerCubit>().moveUpNext,
        proxyDecorator: (child, _, _) => Material(
          color: context.colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
          elevation: 6,
          child: child,
        ),
        itemBuilder: (context, index) => _QueuedSong(
          key: ValueKey(upNext[index].id),
          track: upNext[index],
          index: index,
        ),
      );
    },
  );
}

class _QueuedSong extends StatelessWidget {
  const _QueuedSong({required this.track, required this.index, super.key});

  final Track track;
  final int index;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlayerCubit>();
    return SwipeActions(
      left: SwipeAction(
        icon: AppIcons.remove,
        label: 'Remove from queue',
        onSwiped: () => cubit.removeFromQueue(track),
        takesRowAway: true,
      ),
      inset: sheetInset,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: sheetInset),
        child: _row(context),
      ),
    );
  }

  // The two ways to drag sit side by side. Nested, both would answer the same
  // touch, and the list can only call off one of them.
  Widget _row(BuildContext context) => Row(
    children: [
      Expanded(
        child: ReorderableDelayedDragStartListener(
          index: index,
          child: ActionRow(
            cover: track.cover,
            artworkUrl: track.artworkUrl,
            title: track.title,
            subtitle: track.artist,
            onTap: () {
              context.playSong(track);
              Navigator.pop(context);
            },
          ),
        ),
      ),
      ReorderableDragStartListener(
        index: index,
        child: Tooltip(
          message: 'Move ${track.title}',
          // A press is for dragging.
          triggerMode: TooltipTriggerMode.manual,
          child: SizedBox.square(
            dimension: 44,
            child: Align(
              alignment: Alignment.centerRight,
              child: AppIcon(
                AppIcons.drag,
                size: 22,
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _NothingQueued extends StatelessWidget {
  const _NothingQueued();

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: sheetInset),
    sliver: SliverToBoxAdapter(
      child: Text(
        'Nothing queued. Swipe a song right to add it.',
        style: context.text.bodyMedium!.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}
