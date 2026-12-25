import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/load_status.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../../core/widgets/song_list.dart';
import '../cubit/search_cubit.dart';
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
          bottom: state.hasQuery ? 24 : 20,
          child: SearchField(controller: _controller),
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
          LoadStatus.ready => SongList(
            title: _title(state),
            tracks: state.results,
            emptyText: _emptyText(state),
          ),
        },
      ],
    );
  }

  static String _title(SearchState state) {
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
