import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../core/theme/theme_context.dart';
import '../../core/toast/toast_cubit.dart';
import '../../core/widgets/action_row.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/labelled_text_field.dart';
import '../../core/widgets/page_back_button.dart';
import '../../core/widgets/pill_button.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/playlist_cubit.dart';

/// Renames one of the user's own playlists, takes songs off it, or deletes it
/// and leaves its page.
Future<void> showEditPlaylistSheet(
  BuildContext context,
  PlaylistCubit cubit,
) async {
  final playlist = cubit.state.playlist;
  if (playlist == null) return;
  final router = GoRouter.of(context);
  final toast = context.read<ToastCubit>();
  final deletes = await showAppSliverSheet<bool>(
    context,
    title: 'Edit playlist',
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _EditPlaylist(name: playlist.name),
    ),
  );
  if (deletes != true || cubit.isClosed) return;
  final name = cubit.state.playlist?.name ?? playlist.name;
  unawaited(cubit.delete());
  goBack(router);
  toast.show('Deleted $name');
}

class _EditPlaylist extends StatefulWidget {
  const _EditPlaylist({required this.name});

  final String name;

  @override
  State<_EditPlaylist> createState() => _EditPlaylistState();
}

class _EditPlaylistState extends State<_EditPlaylist> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _rename() => unawaited(context.read<PlaylistCubit>().rename(_name.text));

  Future<void> _delete(Playlist playlist) async {
    _rename();
    final confirmed = await _confirmDeleting(context, playlist);
    if (confirmed && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final playlist = context.watch<PlaylistCubit>().state.playlist;
    if (playlist == null) {
      return const SliverToBoxAdapter(
        child: Text('This playlist was deleted.'),
      );
    }
    final tracks = playlist.tracks;
    return PopScope(
      // Like the switches in other sheets, a new name needs no saving.
      onPopInvokedWithResult: (didPop, _) => _rename(),
      child: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LabelledTextField(
                  label: 'Name',
                  hint: playlist.name,
                  controller: _name,
                  onSubmitted: _rename,
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => _delete(playlist),
                  child: const Text('Delete playlist'),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
          SliverList.builder(
            itemCount: tracks.length,
            itemBuilder: (context, index) => ActionRow(
              key: ValueKey(tracks[index].id),
              cover: tracks[index].cover,
              artworkUrl: tracks[index].artworkUrl,
              title: tracks[index].title,
              subtitle: tracks[index].artist,
              action: 'Remove',
              onTap: () =>
                  context.read<PlaylistCubit>().removeTrack(tracks[index]),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirmDeleting(BuildContext context, Playlist playlist) async {
  final confirmed = await showAppSheet<bool>(
    context,
    title: 'Delete ${playlist.name}?',
    closeLabel: 'Cancel',
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Text(
          context.read<SettingsCubit>().state.signedIn
              ? 'It will be gone from all your phones. Songs saved on this '
                    'phone stay.'
              : 'Songs saved on this phone stay.',
          style: context.text.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        PillButton.large(
          label: 'Delete',
          background: context.colors.primary,
          foreground: context.colors.onPrimary,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
