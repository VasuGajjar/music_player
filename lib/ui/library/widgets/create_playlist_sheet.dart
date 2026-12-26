import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/playlist.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/labelled_text_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/setting_switch.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/library_cubit.dart';

/// Asks for a name and creates the playlist. Null if the user backs out.
Future<Playlist?> showCreatePlaylistSheet(
  BuildContext context,
  LibraryCubit cubit,
) => showAppSheet(
  context,
  title: 'New playlist',
  closeLabel: 'Cancel',
  builder: (_) => _CreatePlaylistForm(cubit: cubit),
);

class _CreatePlaylistForm extends StatefulWidget {
  const _CreatePlaylistForm({required this.cubit});

  final LibraryCubit cubit;

  @override
  State<_CreatePlaylistForm> createState() => _CreatePlaylistFormState();
}

class _CreatePlaylistFormState extends State<_CreatePlaylistForm> {
  final _name = TextEditingController();
  bool _friendsCanAdd = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final playlist = await widget.cubit.createPlaylist(
      name: _name.text,
      friendsCanAdd: _friendsCanAdd,
    );
    if (mounted) Navigator.pop(context, playlist);
  }

  @override
  Widget build(BuildContext context) {
    final canShare = context.select(
      (SettingsCubit cubit) => cubit.state.canShare,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        LabelledTextField(
          label: 'Name',
          hint: 'Road trip, Sunday lunch…',
          controller: _name,
          onSubmitted: _create,
        ),
        if (canShare)
          SettingSwitch(
            title: 'Friends can add songs',
            subtitle: 'Once you share the link',
            value: _friendsCanAdd,
            onChanged: (value) => setState(() => _friendsCanAdd = value),
          ),
        PillButton.large(
          label: 'Create playlist',
          background: context.colors.primary,
          foreground: context.colors.onPrimary,
          onPressed: _create,
        ),
      ],
    );
  }
}
