import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/playlist.dart';
import '../../core/downloads/download_actions.dart';
import '../../core/downloads/downloads_cubit.dart';
import '../../core/theme/theme_context.dart';
import '../../core/toast/toast_cubit.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../player/player_actions.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/playlist_cubit.dart';
import 'add_songs_sheet.dart';
import 'edit_playlist_sheet.dart';
import 'share_sheet.dart';

/// What can be done with a playlist. Only its owner can add to it, and only
/// once signed in can they share it.
class PlaylistActions extends StatelessWidget {
  const PlaylistActions({
    required this.playlist,
    required this.isAdded,
    super.key,
  });

  final Playlist playlist;
  final bool isAdded;

  @override
  Widget build(BuildContext context) {
    final canShare = context.select(
      (SettingsCubit cubit) => cubit.state.canShare,
    );
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (playlist.isOwn && canShare)
                PillButton(
                  label: 'Share',
                  background: context.colors.inverseSurface,
                  foreground: context.colors.onInverseSurface,
                  onPressed: () => showShareSheet(context, playlist.id),
                ),
              if (!playlist.isOwn) _AddToLibraryButton(isAdded: isAdded),
              _SaveAllButton(playlist: playlist),
              if (playlist.isOwn)
                RoundIconButton(
                  icon: AppIcons.add,
                  label: 'Add songs',
                  background: context.colors.surfaceContainer,
                  onPressed: () => showAddSongsSheet(context, playlist.id),
                ),
              if (playlist.isOwn)
                RoundIconButton(
                  icon: AppIcons.edit,
                  label: 'Edit playlist',
                  background: context.colors.surfaceContainer,
                  onPressed: () => showEditPlaylistSheet(
                    context,
                    context.read<PlaylistCubit>(),
                  ),
                ),
            ],
          ),
        ),
        RoundIconButton(
          icon: AppIcons.play,
          label: 'Play playlist',
          size: 52,
          iconSize: 24,
          background: context.colors.primary,
          foreground: context.colors.onPrimary,
          onPressed: () =>
              context.playSongs(playlist.tracks, sourcePlaylistId: playlist.id),
        ),
      ],
    );
  }
}

class _AddToLibraryButton extends StatelessWidget {
  const _AddToLibraryButton({required this.isAdded});

  final bool isAdded;

  @override
  Widget build(BuildContext context) => PillButton(
    label: isAdded ? 'In library' : 'Add to library',
    selected: isAdded,
    padding: 16,
    background: isAdded ? null : context.colors.inverseSurface,
    foreground: isAdded ? null : context.colors.onInverseSurface,
    onPressed: () async {
      final toast = context.read<ToastCubit>();
      final added = await context.read<PlaylistCubit>().toggleAdded();
      toast.show(added ? 'Added to your library' : 'Removed from your library');
    },
  );
}

class _SaveAllButton extends StatelessWidget {
  const _SaveAllButton({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final label = context.select((DownloadsCubit cubit) {
      final tracks = playlist.tracks;
      if (tracks.isEmpty) return 'Save all';
      if (tracks.every(cubit.state.isSaved)) return 'Saved';
      final allStarted = tracks.every((t) => cubit.state.percentOf(t) != null);
      return allStarted ? 'Saving…' : 'Save all';
    });
    return PillButton(
      label: label,
      padding: 16,
      onPressed: () {
        if (label == 'Save all') context.saveSongs(playlist.tracks);
      },
    );
  }
}
