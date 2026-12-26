import 'package:flutter/material.dart';

import '../../../domain/models/track.dart';
import '../theme/theme_context.dart';
import 'action_row.dart';

/// Songs in a sheet, each with the same thing to do, such as "Add".
class TrackActionList extends StatelessWidget {
  const TrackActionList({
    required this.tracks,
    required this.action,
    required this.onTap,
    super.key,
  });

  final List<Track> tracks;
  final String action;
  final ValueChanged<Track> onTap;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) {
      return Text(
        'Nothing left here.',
        style: context.text.bodyMedium!.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      );
    }
    return Column(
      children: [
        for (final track in tracks)
          ActionRow(
            cover: track.cover,
            artworkUrl: track.artworkUrl,
            title: track.title,
            subtitle: track.artist,
            action: action,
            onTap: () => onTap(track),
          ),
      ],
    );
  }
}
