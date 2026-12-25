import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/downloads/downloads_cubit.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../../core/widgets/song_list.dart';
import '../../player/player_actions.dart';
import '../../playlist/widgets/add_songs_sheet.dart';
import '../cubit/library_cubit.dart';
import 'create_playlist_sheet.dart';
import 'playlist_row.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({required this.showSaved, super.key});

  /// Whether to show songs saved on this phone instead of playlists.
  final bool showSaved;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => LibraryCubit(context.read()),
    child: _LibraryView(showSaved: showSaved),
  );
}

class _LibraryView extends StatelessWidget {
  const _LibraryView({required this.showSaved});

  final bool showSaved;

  @override
  Widget build(BuildContext context) => ScreenScrollView(
    slivers: [
      ScreenSection(
        bottom: 20,
        child: ScreenHeader(
          title: 'Library',
          action: RoundIconButton(
            icon: AppIcons.add,
            label: 'New playlist',
            background: context.colors.surfaceContainer,
            onPressed: () => _create(context),
          ),
        ),
      ),
      ScreenSection(bottom: 20, child: _Segments(showSaved: showSaved)),
      if (showSaved) const _SavedSongs() else const _Playlists(),
    ],
  );

  /// Makes a playlist, opens it, and offers songs to put in it.
  Future<void> _create(BuildContext context) async {
    final playlist = await showCreatePlaylistSheet(
      context,
      context.read<LibraryCubit>(),
    );
    if (playlist == null || !context.mounted) return;
    context.go(Routes.playlist(playlist.id));
    unawaited(showAddSongsSheet(context, playlist.id));
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.showSaved});

  final bool showSaved;

  @override
  Widget build(BuildContext context) {
    Widget segment(String label, String route, {required bool selected}) =>
        PillButton(
          label: label,
          selected: selected,
          background: selected ? context.colors.inverseSurface : null,
          foreground: selected ? context.colors.onInverseSurface : null,
          onPressed: () => context.go(route),
        );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        segment('Playlists', Routes.library, selected: !showSaved),
        segment('Saved on phone', Routes.saved, selected: showSaved),
      ],
    );
  }
}

class _Playlists extends StatelessWidget {
  const _Playlists();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LibraryCubit, List<Playlist>>(
        builder: (context, playlists) => SliverList.separated(
          itemCount: playlists.length,
          separatorBuilder: (_, _) => const SizedBox(height: 4),
          itemBuilder: (context, index) =>
              PlaylistRow(playlist: playlists[index]),
        ),
      );
}

class _SavedSongs extends StatelessWidget {
  const _SavedSongs();

  @override
  Widget build(BuildContext context) {
    final downloads = context.watch<DownloadsCubit>().state;
    final saved = downloads.saved;
    return SliverMainAxisGroup(
      slivers: [
        ScreenSection(
          bottom: 16,
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${songCount(saved.length)} ready offline',
                      style: context.text.titleLarge!.copyWith(
                        letterSpacing: 0,
                      ),
                    ),
                    Text(
                      storageUsed(downloads.megabytes),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              RoundIconButton(
                icon: AppIcons.play,
                label: 'Play saved songs',
                size: 52,
                iconSize: 24,
                background: context.colors.primary,
                foreground: context.colors.onPrimary,
                onPressed: () => context.playSongs(saved),
              ),
            ],
          ),
        ),
        SongList(
          tracks: downloads.onPhone,
          emptyText:
              'Nothing saved yet. Tap the arrow beside a song to keep it here.',
        ),
      ],
    );
  }
}
