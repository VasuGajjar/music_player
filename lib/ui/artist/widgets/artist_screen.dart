import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/artist.dart';
import '../../../domain/models/artist_profile.dart';
import '../../../routing/routes.dart';
import '../../core/load_status.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/page_back_button.dart';
import '../../core/widgets/playlists_shelf.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../../core/widgets/shelf.dart';
import '../../core/widgets/song_list.dart';
import '../../player/player_actions.dart';
import '../cubit/artist_cubit.dart';
import '../open_artist.dart';
import 'artist_header.dart';

/// An artist's profile: their top songs, albums and playlists.
class ArtistScreen extends StatelessWidget {
  const ArtistScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ArtistCubit(id, catalog: context.read())..load(),
    // Opaque, so the page before doesn't show through while this slides in.
    child: const Scaffold(resizeToAvoidBottomInset: false, body: _ArtistView()),
  );
}

class _ArtistView extends StatelessWidget {
  const _ArtistView();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ArtistCubit>().state;
    return ScreenScrollView(
      slivers: [
        const ScreenSection(bottom: 18, child: PageBackButton()),
        ...switch (state.status) {
          LoadStatus.loading => const [ScreenSection(child: LoadingMessage())],
          LoadStatus.failure => [
            ScreenSection(
              child: LoadFailureMessage(
                onRetry: context.read<ArtistCubit>().load,
              ),
            ),
          ],
          LoadStatus.ready => switch (state.profile) {
            null => const [
              ScreenSection(
                child: _Note(
                  "This artist doesn't have a page on YouTube Music.",
                ),
              ),
            ],
            final profile => _profile(context, profile),
          },
        },
      ],
    );
  }

  static List<Widget> _profile(BuildContext context, ArtistProfile profile) {
    final tab = Routes.tabOf(GoRouterState.of(context).uri);
    return [
      ScreenSection(bottom: 14, child: ArtistHeader(artist: profile.artist)),
      if (!profile.hasMusic)
        const ScreenSection(
          bottom: 28,
          child: _Note('There are no songs here.'),
        ),
      if (profile.topSongs.isNotEmpty) ...[
        ScreenSection(bottom: 8, child: _TopSongsBar(profile: profile)),
        SongList(tracks: profile.topSongs, emptyText: ''),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
      ],
      SliverList.builder(
        itemCount: profile.shelves.length,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: PlaylistsShelf(
            title: profile.shelves[index].title,
            playlists: profile.shelves[index].playlists,
            under: tab,
          ),
        ),
      ),
      if (profile.similar.isNotEmpty)
        SliverToBoxAdapter(child: _SimilarArtists(artists: profile.similar)),
    ];
  }
}

/// The heading of the top songs, with a way to see and to play all of them.
class _TopSongsBar extends StatelessWidget {
  const _TopSongsBar({required this.profile});

  final ArtistProfile profile;

  @override
  Widget build(BuildContext context) {
    final all = profile.topSongsId;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            children: [
              Semantics(
                header: true,
                child: Text('Top songs', style: context.text.titleLarge),
              ),
              if (all != null)
                TextButton(
                  onPressed: () => context.push(
                    Routes.playlist(
                      all,
                      under: Routes.tabOf(GoRouterState.of(context).uri),
                    ),
                  ),
                  child: const Text('Show all'),
                ),
            ],
          ),
        ),
        const _PlayButton(),
      ],
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ArtistCubit>();
    final busy = context.select(
      (ArtistCubit cubit) => cubit.state.gettingSongs,
    );
    return RoundIconButton(
      icon: AppIcons.play,
      label: 'Play top songs',
      size: 52,
      iconSize: 24,
      background: context.colors.primary,
      foreground: context.colors.onPrimary,
      busy: busy,
      onPressed: () async {
        if (busy) return;
        final songs = await cubit.allTopSongs();
        if (context.mounted) await context.playSongs(songs);
      },
    );
  }
}

class _SimilarArtists extends StatelessWidget {
  const _SimilarArtists({required this.artists});

  final List<Artist> artists;

  @override
  Widget build(BuildContext context) => Shelf(
    title: 'Fans might also like',
    items: [
      for (final artist in artists)
        ShelfItem(
          cover: artist.cover,
          artworkUrl: artist.artworkUrl,
          isRound: true,
          title: artist.name,
          subtitle: artist.description,
          onTap: () => context.openArtist(artist.id),
        ),
    ],
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyMedium!.copyWith(
      color: context.colors.onSurfaceVariant,
    ),
  );
}
