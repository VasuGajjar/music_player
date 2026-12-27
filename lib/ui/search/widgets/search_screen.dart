import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/artist.dart';
import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/load_status.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/choice_pills.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/playlists_shelf.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../../core/widgets/song_list.dart';
import '../cubit/search_cubit.dart';
import 'artist_row.dart';
import 'mood_grid.dart';
import 'search_field.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SearchCubit(
      catalog: context.read(),
      downloads: context.read(),
      settings: context.read(),
    )..load(),
    child: const _SearchView(),
  );
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Typing and clearing both go through the field.
    _controller.addListener(
      () => context.read<SearchCubit>().search(_controller.text),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SearchCubit>();
    final state = context.watch<SearchCubit>().state;
    return ScreenScrollView(
      slivers: [
        const ScreenSection(bottom: 20, child: ScreenHeader(title: 'Search')),
        ScreenSection(
          bottom: state.hasQuery && !state.hasKinds ? 24 : 20,
          child: SearchField(controller: _controller),
        ),
        if (state.hasKinds)
          ScreenSection(
            bottom: 16,
            child: ChoicePills(
              labels: const {
                SearchKind.songs: 'Songs',
                SearchKind.artists: 'Artists',
                SearchKind.playlists: 'Playlists',
                SearchKind.videos: 'Videos',
              },
              picked: state.kind,
              onPicked: cubit.pick,
            ),
          ),
        if (!state.hasQuery && !state.offline && state.moods.isNotEmpty)
          ScreenSection(
            bottom: 24,
            child: MoodGrid(
              moods: state.moods,
              onPick: (mood) => context.go(Routes.mood(mood)),
            ),
          ),
        switch (state.status) {
          LoadStatus.loading => const ScreenSection(child: LoadingMessage()),
          LoadStatus.failure => ScreenSection(
            child: LoadFailureMessage(onRetry: cubit.load),
          ),
          LoadStatus.ready => switch (state.searched) {
            SearchKind.songs => SongList(
              title: _title(state),
              tracks: state.results,
              emptyText: _emptyText(state),
            ),
            SearchKind.artists => _Artists(artists: state.artists),
            SearchKind.playlists => _Playlists(shelves: state.playlists),
            SearchKind.videos => SongList(
              tracks: state.videos,
              emptyText:
                  "No official videos match. Try the song's name with the "
                  "artist's.",
            ),
          },
        },
      ],
    );
  }

  /// The picked pill says it already.
  static String? _title(SearchState state) {
    if (state.hasKinds) return null;
    if (state.hasQuery) return 'Songs';
    return state.offline ? 'Ready to play' : 'Popular right now';
  }

  static String _emptyText(SearchState state) {
    if (!state.offline) {
      return 'No songs match. Try another spelling, or an artist.';
    }
    return state.hasQuery
        ? 'No saved songs match. Go online to search everything.'
        : 'Nothing saved yet. Go online and save a few songs.';
  }
}

/// Artists that match, best first.
class _Artists extends StatelessWidget {
  const _Artists({required this.artists});

  final List<Artist> artists;

  @override
  Widget build(BuildContext context) => artists.isEmpty
      ? const _NoMatch('No artists match. Try another spelling.')
      : SliverList.builder(
          itemCount: artists.length,
          itemBuilder: (context, index) => ArtistRow(artist: artists[index]),
        );
}

/// Playlists that match, on a shelf for each kind of maker.
class _Playlists extends StatelessWidget {
  const _Playlists({required this.shelves});

  final List<PlaylistShelf> shelves;

  @override
  Widget build(BuildContext context) => shelves.isEmpty
      ? const _NoMatch(
          'No playlists match. Try another spelling, or fewer words.',
        )
      : SliverList.separated(
          itemCount: shelves.length,
          separatorBuilder: (_, _) => const SizedBox(height: 28),
          itemBuilder: (context, index) => PlaylistsShelf(
            title: shelves[index].title,
            playlists: shelves[index].playlists,
            under: Routes.search,
          ),
        );
}

class _NoMatch extends StatelessWidget {
  const _NoMatch(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => ScreenSection(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: context.text.bodyMedium!.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}
