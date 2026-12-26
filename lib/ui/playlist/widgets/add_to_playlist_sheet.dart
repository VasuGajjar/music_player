import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/playlist.dart';
import '../../../domain/models/track.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../../core/toast/toast_cubit.dart';
import '../../core/widgets/action_row.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../library/cubit/library_cubit.dart';
import '../../library/widgets/create_playlist_sheet.dart';

/// Asks which of the user's playlists [track] should go on.
Future<void> showAddToPlaylistSheet(BuildContext context, Track track) =>
    showAppSheet(
      context,
      title: 'Add to playlist',
      closeLabel: 'Cancel',
      builder: (_) => BlocProvider(
        create: (context) => LibraryCubit(context.read()),
        child: _AddToPlaylist(track: track),
      ),
    );

class _AddToPlaylist extends StatelessWidget {
  const _AddToPlaylist({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final playlists = context.watch<LibraryCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PillButton(
            label: 'New playlist',
            background: context.colors.surfaceContainerHigh,
            onPressed: () => _create(context),
          ),
        ),
        const SizedBox(height: 10),
        for (final playlist in playlists)
          if (playlist.isOwn)
            ActionRow(
              cover: playlist.cover,
              artworkUrl: playlist.artworkUrl,
              title: playlist.name,
              subtitle: trackCount(playlist.tracks),
              action: playlist.contains(track) ? 'Added' : 'Add',
              onTap: playlist.contains(track)
                  ? null
                  : () => _add(context, playlist),
            ),
      ],
    );
  }

  Future<void> _create(BuildContext context) async {
    final playlist = await showCreatePlaylistSheet(
      context,
      context.read<LibraryCubit>(),
    );
    if (playlist != null && context.mounted) await _add(context, playlist);
  }

  Future<void> _add(BuildContext context, Playlist playlist) async {
    final toast = context.read<ToastCubit>();
    await context.read<LibraryCubit>().addTrack(playlist.id, track);
    toast.show('Added to ${playlist.name}');
    if (context.mounted) Navigator.pop(context);
  }
}
