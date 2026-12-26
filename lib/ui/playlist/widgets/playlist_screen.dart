import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/playlist.dart';
import '../../../domain/models/track.dart';
import '../../../routing/routes.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/page_back_button.dart';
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
    if (playlist == null) {
      return ScreenScrollView(
        slivers: [
          const ScreenSection(bottom: 18, child: PageBackButton()),
          ScreenSection(
            child: switch (state) {
              PlaylistState(isDeleted: true) => const Text(
                'This playlist was deleted.',
              ),
              PlaylistState(hasFailed: true) => LoadFailureMessage(
                onRetry: context.read<PlaylistCubit>().load,
              ),
              _ => const LoadingMessage(),
            },
          ),
        ],
      );
    }
    // The queue is the whole playlist in the order shown: songs, then videos.
    final songs = [
      for (final track in playlist.tracks)
        if (!track.isVideo) track,
    ];
    final videos = [
      for (final track in playlist.tracks)
        if (track.isVideo) track,
    ];
    final queue = [...songs, ...videos];
    return ScreenScrollView(
      slivers: [
        ScreenSection(bottom: 18, child: PlaylistHeader(playlist: playlist)),
        ScreenSection(
          bottom: 14,
          child: PlaylistActions(playlist: playlist, isAdded: state.isAdded),
        ),
        SongList(
          tracks: songs,
          queue: queue,
          sourcePlaylistId: playlist.id,
          // "Added by you" says nothing until there is someone else.
          addedBy: {
            if (playlist.members.isNotEmpty)
              for (final entry in playlist.entries)
                entry.track.id: ?entry.addedBy,
          },
          emptyText: _emptyText(playlist, videos),
        ),
        if (videos.isNotEmpty) ...[
          const SliverPadding(padding: EdgeInsets.only(top: 24)),
          SongList(
            title: 'Videos',
            tracks: videos,
            queue: queue,
            sourcePlaylistId: playlist.id,
            emptyText: '',
          ),
        ],
      ],
    );
  }

  static String _emptyText(Playlist playlist, List<Track> videos) {
    if (playlist.isOwn) return 'No songs yet. Tap the plus to add some.';
    return videos.isEmpty
        ? 'There are no songs here.'
        : 'This playlist only has videos.';
  }
}
