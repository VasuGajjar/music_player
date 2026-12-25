import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/theme/cover_palette.dart';
import '../../core/theme/theme_context.dart';
import '../../core/toast/toast_cubit.dart';
import '../../core/widgets/labelled_text_field.dart';
import '../../core/widgets/pill_button.dart';
import '../cubit/join_cubit.dart';

class JoinForm extends StatefulWidget {
  const JoinForm({required this.playlist, super.key});

  final Playlist playlist;

  @override
  State<JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<JoinForm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _joinAsGuest() async =>
      _finish(await context.read<JoinCubit>().joinAsGuest(_name.text));

  Future<void> _joinSignedIn() async =>
      _finish(await context.read<JoinCubit>().joinSignedIn(_name.text));

  void _finish(String? joinedAs) {
    if (!mounted) return;
    final toast = context.read<ToastCubit>();
    if (joinedAs == null) {
      toast.show('The owner asks friends to sign in.');
      return;
    }
    toast.show('$joinedAs joined ${widget.playlist.name}');
    context.go(Routes.playlist(widget.playlist.id));
  }

  @override
  Widget build(BuildContext context) {
    final playlist = widget.playlist;
    final palette = CoverPalette.of(playlist.cover);
    final medium = context.text.bodyMedium!.copyWith(
      fontWeight: FontWeight.w500,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${context.read<JoinCubit>().ownerName} wants you on',
              style: context.text.bodyLarge,
            ),
            const SizedBox(height: 2),
            Semantics(
              header: true,
              child: Text(playlist.name, style: context.text.displaySmall),
            ),
            const SizedBox(height: 6),
            Text(_terms(playlist), style: medium),
          ],
        ),
        LabelledTextField(
          label: 'Your name',
          hint: 'So friends know who added what',
          controller: _name,
          onSubmitted: _joinAsGuest,
          gap: 6,
        ),
        PillButton.large(
          label: 'Join as guest',
          background: palette.ink,
          foreground: palette.background,
          onPressed: _joinAsGuest,
        ),
        TextButton(
          onPressed: _joinSignedIn,
          child: const Text('Sign in instead'),
        ),
      ],
    );
  }

  static String _terms(Playlist playlist) => [
    playlist.friendsCanAdd
        ? 'Listen along and add your own songs.'
        : 'Listen along.',
    playlist.requiresSignIn ? 'Sign in to join.' : "You don't need an account.",
  ].join(' ');
}
