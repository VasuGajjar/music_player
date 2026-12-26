import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/artist.dart';
import '../../../domain/models/track.dart';
import '../../artist/open_artist.dart';
import '../../core/theme/theme_context.dart';
import '../../core/toast/toast_cubit.dart';
import '../../core/widgets/app_sheet.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/player_cubit.dart';

/// Who made [track]. Tap to see their profile, or to pick one of several.
class ArtistName extends StatefulWidget {
  const ArtistName({required this.track, super.key});

  final Track track;

  @override
  State<ArtistName> createState() => _ArtistNameState();
}

class _ArtistNameState extends State<ArtistName> {
  bool _looking = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: _looking ? null : _open,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Opacity(
          opacity: _looking ? 0.6 : 1,
          child: Text(
            widget.track.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyLarge,
          ),
        ),
      ),
    ),
  );

  Future<void> _open() async {
    final track = widget.track;
    final toast = context.read<ToastCubit>();
    if (context.read<SettingsCubit>().state.offline) {
      toast.show('Go online to see artists.');
      return;
    }
    setState(() => _looking = true);
    final artists = await context.read<PlayerCubit>().artistsOf(track);
    if (!mounted) return;
    setState(() => _looking = false);

    switch (artists) {
      case null:
        toast.show("Couldn't open ${track.artist}. Try again.");
      case []:
        toast.show("Couldn't find a page for ${track.artist}.");
      case [final artist]:
        context.openArtist(artist.id);
      default:
        final artist = await _pickArtist(context, artists);
        if (artist != null && mounted) context.openArtist(artist.id);
    }
  }
}

Future<Artist?> _pickArtist(BuildContext context, List<Artist> artists) =>
    showAppSheet(
      context,
      title: 'Which artist?',
      closeLabel: 'Cancel',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final artist in artists)
            InkWell(
              onTap: () => Navigator.pop(context, artist),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(artist.name, style: context.text.titleMedium),
              ),
            ),
        ],
      ),
    );
