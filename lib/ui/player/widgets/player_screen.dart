import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/track.dart';
import '../../../routing/routes.dart';
import '../../core/downloads/download_actions.dart';
import '../../core/downloads/downloads_cubit.dart';
import '../../core/theme/cover_theme.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/redirect.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../playlist/widgets/share_sheet.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/player_cubit.dart';
import 'player_controls.dart';
import 'queue_sheet.dart';
import 'seek_bar.dart';

/// The current song, full screen, in its cover's colours.
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final track = context.select((PlayerCubit cubit) => cubit.state.track);
    if (track == null) return const Redirect(to: Routes.home);
    return CoverTheme(
      style: track.cover,
      artworkUrl: track.artworkUrl,
      builder: (context, palette) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: palette.overlay,
        child: Scaffold(
          backgroundColor: palette.background,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: _PlayerLayout(track: track),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gives the artwork whatever height the controls leave. Scrolls only when the
/// window is too short for the controls themselves.
class _PlayerLayout extends StatelessWidget {
  const _PlayerLayout({required this.track});

  /// Everything but text, with the artwork at its smallest.
  static const _minFixedHeight = 400.0;

  /// The text at its default size, with a two-line title.
  static const _textHeight = 120.0;

  final Track track;

  @override
  Widget build(BuildContext context) {
    final minHeight =
        _minFixedHeight + MediaQuery.textScalerOf(context).scale(_textHeight);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: SizedBox(
          height: max(constraints.maxHeight, minHeight),
          child: Column(
            children: [
              const SizedBox(height: 8),
              const _TopBar(),
              Expanded(child: _Artwork(track: track)),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                child: Column(
                  children: [
                    _TitleRow(track: track),
                    const SizedBox(height: 4),
                    const SeekBar(),
                    const SizedBox(height: 8),
                    const PlayerControls(),
                    const SizedBox(height: 14),
                    _BottomActions(track: track),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final track = context.select((PlayerCubit cubit) => cubit.state.track);
    final fromPhone =
        context.select((SettingsCubit cubit) => cubit.state.offline) ||
        context.select(
          (DownloadsCubit cubit) => track != null && cubit.state.isSaved(track),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          RoundIconButton(
            icon: AppIcons.close,
            label: 'Close player',
            iconSize: 26,
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
          ),
          Expanded(
            child: Text(
              fromPhone
                  ? 'Playing from this phone'
                  : 'Playing from YouTube Music',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium,
            ),
          ),
          RoundIconButton(
            icon: AppIcons.queue,
            label: 'Up next',
            iconSize: 24,
            onPressed: () => showQueueSheet(context),
          ),
        ],
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Align(
      alignment: Alignment.topCenter,
      child: CoverArt(
        style: track.cover,
        artworkUrl: track.artworkUrl,
        size: constraints.biggest.shortestSide,
        showBackground: false,
      ),
    ),
  );
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final liked = context.select((PlayerCubit cubit) => cubit.state.liked);
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.headlineLarge,
                ),
              ),
              Text(
                track.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge,
              ),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(10, 0),
          child: RoundIconButton(
            icon: liked ? AppIcons.liked : AppIcons.like,
            label: 'Like',
            selected: liked,
            size: 48,
            iconSize: 28,
            onPressed: context.read<PlayerCubit>().toggleLike,
          ),
        ),
      ],
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final (percent, hasFailed) = context.select(
      (DownloadsCubit cubit) =>
          (cubit.state.percentOf(track), cubit.state.hasFailed(track)),
    );
    final playlistId = context.select(
      (PlayerCubit cubit) => cubit.state.shareablePlaylistId,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 12,
      children: [
        Flexible(
          child: _TextAction(
            label: switch (percent) {
              _ when hasFailed => "Couldn't save. Retry",
              null => 'Save to phone',
              >= 100 => 'Saved on phone',
              _ => 'Saving, $percent%',
            },
            onPressed: () => context.toggleSaved(track),
          ),
        ),
        if (playlistId != null)
          Flexible(
            child: _TextAction(
              label: 'Share playlist',
              onPressed: () => showShareSheet(context, playlistId),
            ),
          ),
      ],
    );
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}
