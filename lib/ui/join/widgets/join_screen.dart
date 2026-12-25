import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/playlist.dart';
import '../../../routing/routes.dart';
import '../../core/theme/cover_palette.dart';
import '../../core/theme/cover_theme.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/redirect.dart';
import '../cubit/join_cubit.dart';
import 'join_form.dart';

/// What a friend sees when they open a share link.
class JoinScreen extends StatelessWidget {
  const JoinScreen({required this.playlistId, super.key});

  final String playlistId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        JoinCubit(playlistId, library: context.read(), session: context.read()),
    child: BlocBuilder<JoinCubit, Playlist?>(
      builder: (context, playlist) => playlist == null
          ? const Redirect(to: Routes.library)
          : _JoinView(playlist: playlist),
    ),
  );
}

class _JoinView extends StatelessWidget {
  const _JoinView({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: CoverTheme.overlayFor(playlist.cover),
    child: CoverTheme(
      style: playlist.cover,
      child: Scaffold(
        backgroundColor: CoverPalette.of(playlist.cover).background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 600,
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: _content(context, constraints.maxHeight),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context, double height) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Builder(
        builder: (context) => Text(
          'Viber',
          style: context.text.titleMedium!.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CoverArt(
            style: playlist.cover,
            size: min(300, height * 0.38),
            showBackground: false,
          ),
        ),
      ),
      JoinForm(playlist: playlist),
    ],
  );
}
