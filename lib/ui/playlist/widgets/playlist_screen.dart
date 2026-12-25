import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../routing/routes.dart';
import '../../core/widgets/redirect.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../../core/widgets/song_list.dart';
import '../cubit/playlist_cubit.dart';
import 'playlist_actions.dart';
import 'playlist_header.dart';

class PlaylistScreen extends StatelessWidget {
  const PlaylistScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        PlaylistCubit(id, library: context.read(), catalog: context.read())
          ..load(),
    // Opaque, so the library doesn't show through while this slides in.
    child: const Scaffold(
      resizeToAvoidBottomInset: false,
      body: _PlaylistView(),
    ),
  );
}

class _PlaylistView extends StatelessWidget {
  const _PlaylistView();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PlaylistCubit>().state;
    if (state.isMissing) return const Redirect(to: Routes.library);
    final playlist = state.playlist;
    if (playlist == null) return const SizedBox.shrink();
    return ScreenScrollView(
      slivers: [
        ScreenSection(bottom: 18, child: PlaylistHeader(playlist: playlist)),
        ScreenSection(
          bottom: 14,
          child: PlaylistActions(playlist: playlist, isAdded: state.isAdded),
        ),
        SongList(
          tracks: playlist.tracks,
          sourcePlaylistId: playlist.id,
          // "Added by you" says nothing until there is someone else.
          addedBy: {
            if (playlist.members.isNotEmpty)
              for (final entry in playlist.entries)
                entry.track.id: ?entry.addedBy,
          },
          emptyText: 'No songs yet. Tap the plus to add some.',
        ),
      ],
    );
  }
}
