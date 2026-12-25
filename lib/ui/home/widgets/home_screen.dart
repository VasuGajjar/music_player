import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/formatters.dart';
import '../../core/load_status.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../../core/widgets/song_list.dart';
import '../../player/player_actions.dart';
import '../../settings/widgets/settings_sheet.dart';
import '../cubit/home_cubit.dart';
import 'offline_banner.dart';
import 'shelf.dart';
import 'shortcut_tiles.dart';

const _gap = 28.0;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => HomeCubit(
      catalog: context.read(),
      library: context.read(),
      downloads: context.read(),
      settings: context.read(),
    )..load(),
    child: const _HomeView(),
  );
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HomeCubit>().state;
    return ScreenScrollView(
      slivers: [
        ScreenSection(
          bottom: _gap,
          child: ScreenHeader(
            title: 'Viber',
            action: RoundIconButton(
              icon: AppIcons.account,
              label: 'Settings',
              background: context.colors.surfaceContainer,
              onPressed: () => showSettingsSheet(context),
            ),
          ),
        ),
        if (state.offline)
          const ScreenSection(bottom: _gap, child: OfflineBanner()),
        ScreenSection(
          bottom: _gap,
          child: ShortcutTiles(playlists: state.playlists),
        ),
        if (state.offline)
          SongList(
            title: 'Ready to play',
            tracks: state.saved,
            emptyText: 'Nothing saved yet. Go online and save a few songs.',
          )
        else
          ..._discovery(context, state),
      ],
    );
  }

  List<Widget> _discovery(BuildContext context, HomeState state) =>
      switch (state.status) {
        LoadStatus.loading => const [ScreenSection(child: LoadingMessage())],
        LoadStatus.failure => [
          ScreenSection(
            child: LoadFailureMessage(onRetry: context.read<HomeCubit>().load),
          ),
        ],
        LoadStatus.ready => [
          SliverPadding(
            padding: const EdgeInsets.only(bottom: _gap),
            sliver: SliverToBoxAdapter(
              child: Shelf(
                title: 'New on YouTube Music',
                items: [
                  for (final track in state.newReleases)
                    ShelfItem(
                      cover: track.cover,
                      title: track.title,
                      subtitle: track.artist,
                      onTap: () =>
                          context.playSong(track, queue: state.newReleases),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(bottom: _gap),
            sliver: SliverToBoxAdapter(
              child: Shelf(
                title: 'Playlists by YouTube Music',
                items: [
                  for (final playlist in state.curated)
                    ShelfItem(
                      cover: playlist.cover,
                      title: playlist.name,
                      subtitle: songCount(playlist.entries.length),
                      onTap: () => context.go(Routes.playlist(playlist.id)),
                    ),
                ],
              ),
            ),
          ),
          SongList(
            title: 'Played recently',
            tracks: state.recentlyPlayed,
            emptyText: 'Songs you play will show up here.',
          ),
        ],
      };
}
