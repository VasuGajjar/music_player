import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../../player/cubit/player_cubit.dart';
import '../../player/player_actions.dart';
import '../../playlist/widgets/add_to_playlist_sheet.dart';
import '../downloads/download_actions.dart';
import '../downloads/downloads_cubit.dart';
import '../theme/theme_context.dart';
import 'app_icon.dart';
import 'cover_art.dart';
import 'round_icon_button.dart';
import 'saving_ring.dart';
import 'screen_scroll_view.dart';
import 'swipe_actions.dart';

/// A song in a list. Tap to play the list from here, swipe right to queue the
/// song, swipe left to save it, or put it on a playlist with the plus.
class SongRow extends StatelessWidget {
  const SongRow({
    required this.track,
    required this.queue,
    super.key,
    this.sourcePlaylistId,
    this.addedBy,
    this.swipeRemoves = false,
  });

  final Track track;

  /// The list this row belongs to, which becomes the play queue.
  final List<Track> queue;
  final String? sourcePlaylistId;
  final String? addedBy;

  /// Whether swiping left takes a saved song off the phone. Only for where it
  /// is plain to see that the song is saved.
  final bool swipeRemoves;

  @override
  Widget build(BuildContext context) {
    final inset = context.screenInset;
    final isCurrent = context.select(
      (PlayerCubit cubit) => cubit.state.track?.id == track.id,
    );
    final removes =
        swipeRemoves &&
        context.select((DownloadsCubit cubit) => cubit.state.isSaved(track));
    final row = Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => context.playSong(
              track,
              queue: queue,
              sourcePlaylistId: sourcePlaylistId,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(inset, 8, 0, 8),
              child: Row(
                spacing: 12,
                children: [
                  CoverArt(
                    style: track.cover,
                    artworkUrl: track.artworkUrl,
                    size: 48,
                    radius: 4,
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
                            color: isCurrent ? context.colors.primary : null,
                          ),
                        ),
                        _Subtitle(track: track, addedBy: addedBy),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SavingRing(track: track),
        // The icon is smaller than its touch target, so pull it out to line up
        // with the edge of the content.
        Padding(
          padding: EdgeInsets.only(right: inset - 10),
          child: RoundIconButton(
            icon: AppIcons.add,
            label: 'Add ${track.title} to a playlist',
            iconSize: 22,
            foreground: context.colors.onSurfaceVariant,
            onPressed: () => showAddToPlaylistSheet(context, track),
          ),
        ),
      ],
    );
    return SwipeActions(
      left: removes
          ? SwipeAction(
              icon: AppIcons.remove,
              label: 'Remove from phone',
              onSwiped: () => context.toggleSaved(track),
            )
          : SwipeAction(
              icon: AppIcons.save,
              label: 'Save to phone',
              onSwiped: () => context.saveSong(track),
            ),
      right: SwipeAction(
        icon: AppIcons.queue,
        label: 'Add to queue',
        onSwiped: () => context.queueSong(track),
      ),
      child: row,
    );
  }
}

class _Subtitle extends StatelessWidget {
  const _Subtitle({required this.track, required this.addedBy});

  final Track track;
  final String? addedBy;

  @override
  Widget build(BuildContext context) {
    final (percent, hasFailed) = context.select(
      (DownloadsCubit cubit) =>
          (cubit.state.percentOf(track), cubit.state.hasFailed(track)),
    );
    return Text(
      switch (percent) {
        _ when hasFailed => "Couldn't save. Swipe left to retry.",
        final percent? when percent < 100 => 'Saving, $percent%',
        _ => [
          track.artist,
          if (addedBy != null) 'added by $addedBy',
        ].join(', '),
      },
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.text.bodySmall,
    );
  }
}
