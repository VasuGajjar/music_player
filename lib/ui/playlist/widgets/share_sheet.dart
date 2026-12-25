import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/setting_switch.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/playlist_cubit.dart';
import '../share_link.dart';

/// Shares one of the user's own playlists.
Future<void> showShareSheet(BuildContext context, String playlistId) {
  final cubit = PlaylistCubit(
    playlistId,
    library: context.read(),
    catalog: context.read(),
  );
  unawaited(cubit.load());
  // Own playlists are found at once, so the name is ready for the title.
  final playlist = cubit.state.playlist;
  if (playlist == null) return cubit.close();
  return showAppSheet<void>(
    context,
    title: 'Share ${playlist.name}',
    builder: (_) => BlocProvider.value(value: cubit, child: const _ShareView()),
  ).whenComplete(cubit.close);
}

class _ShareView extends StatelessWidget {
  const _ShareView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlaylistCubit>();
    final playlist = context.watch<PlaylistCubit>().state.playlist!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        _LinkBox(link: shareLink(playlist)),
        Column(
          spacing: 14 - SettingSwitch.touchPadding,
          children: [
            SettingSwitch(
              title: 'Friends can add songs',
              subtitle: 'Off means they can only listen',
              value: playlist.friendsCanAdd,
              onChanged: cubit.setFriendsCanAdd,
            ),
            SettingSwitch(
              title: 'Ask friends to sign in',
              subtitle: 'Off lets guests join with just a name',
              value: playlist.requiresSignIn,
              onChanged: cubit.setRequiresSignIn,
            ),
          ],
        ),
        _Members(members: playlist.members),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: context.colors.onSurface,
          ),
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.pop(context);
            unawaited(router.push(Routes.join(playlist.id)));
          },
          child: const Text('See what friends see'),
        ),
      ],
    );
  }
}

class _LinkBox extends StatefulWidget {
  const _LinkBox({required this.link});

  final String link;

  @override
  State<_LinkBox> createState() => _LinkBoxState();
}

class _LinkBoxState extends State<_LinkBox> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: 'https://${widget.link}'));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Text(
            widget.link,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        PillButton(
          label: _copied ? 'Copied' : 'Copy link',
          background: context.colors.primary,
          foreground: context.colors.onPrimary,
          onPressed: _copy,
        ),
      ],
    ),
  );
}

class _Members extends StatelessWidget {
  const _Members({required this.members});

  final List<Member> members;

  @override
  Widget build(BuildContext context) {
    final owner = context.select(
      (SettingsCubit cubit) => cubit.state.session.displayName,
    );
    final [ownerColor, ...friendColors] = context.appColors.avatars;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Semantics(
            header: true,
            child: Text('On this playlist', style: context.text.titleSmall),
          ),
        ),
        _MemberRow(
          initial: owner,
          name: 'You',
          role: 'Owner',
          color: ownerColor,
        ),
        for (final (index, member) in members.indexed)
          _MemberRow(
            initial: member.name,
            name: member.name,
            role: switch (member.kind) {
              MemberKind.signedIn => 'Signed in',
              MemberKind.guest => 'Guest',
            },
            color: friendColors[index % friendColors.length],
          ),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.initial,
    required this.name,
    required this.role,
    required this.color,
  });

  /// The name whose first letter goes in the avatar.
  final String initial;
  final String name;
  final String role;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      spacing: 12,
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 17,
            backgroundColor: color,
            child: Text(
              initial.characters.first.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: context.text.titleSmall!.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colors.onPrimary,
              ),
            ),
          ),
        ),
        Expanded(
          child: Text(
            name,
            style: context.text.bodyMedium!.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(role, style: context.text.bodySmall),
      ],
    ),
  );
}
