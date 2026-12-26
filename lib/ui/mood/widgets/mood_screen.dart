import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/cover_style.dart';
import '../../../domain/models/mood.dart';
import '../../../routing/routes.dart';
import '../../core/load_status.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/page_back_button.dart';
import '../../core/widgets/playlists_shelf.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/screen_scroll_view.dart';
import '../cubit/mood_cubit.dart';

/// Playlists that suit a mood, on a shelf for each kind.
class MoodScreen extends StatelessWidget {
  MoodScreen({required String id, required String name, super.key})
    : mood = Mood(id: id, name: name, cover: CoverStyle.forId(name));

  final Mood mood;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => MoodCubit(mood, catalog: context.read())..load(),
    // Opaque, so the search doesn't show through while this slides in.
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: _MoodView(mood: mood),
    ),
  );
}

class _MoodView extends StatelessWidget {
  const _MoodView({required this.mood});

  final Mood mood;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MoodCubit>().state;
    return ScreenScrollView(
      slivers: [
        const ScreenSection(bottom: 8, child: PageBackButton()),
        ScreenSection(bottom: 24, child: ScreenHeader(title: mood.name)),
        ...switch (state.status) {
          LoadStatus.loading => const [ScreenSection(child: LoadingMessage())],
          LoadStatus.failure => [
            ScreenSection(
              child: LoadFailureMessage(
                onRetry: context.read<MoodCubit>().load,
              ),
            ),
          ],
          LoadStatus.ready when state.shelves.isEmpty => [
            ScreenSection(
              child: Text(
                'There are no playlists here right now.',
                style: context.text.bodyMedium!.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
          LoadStatus.ready => [
            SliverList.builder(
              itemCount: state.shelves.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: PlaylistsShelf(
                  title: state.shelves[index].title,
                  playlists: state.shelves[index].playlists,
                  under: Routes.mood(mood),
                ),
              ),
            ),
          ],
        },
      ],
    );
  }
}
