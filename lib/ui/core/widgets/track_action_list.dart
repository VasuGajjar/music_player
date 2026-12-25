import 'package:flutter/material.dart';

import '../../../domain/models/track.dart';
import '../theme/theme_context.dart';
import 'cover_art.dart';

/// Songs in a sheet, each with the same thing to do: "Add" or "Play".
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
          _Row(track: track, action: action, onTap: () => onTap(track)),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.track, required this.action, required this.onTap});

  final Track track;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        spacing: 12,
        children: [
          CoverArt(
            style: track.cover,
            artworkUrl: track.artworkUrl,
            size: 44,
            radius: 4,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(track.title, style: context.text.titleSmall),
                Text(track.artist, style: context.text.bodySmall),
              ],
            ),
          ),
          Text(
            action,
            style: context.text.titleSmall!.copyWith(
              color: context.colors.primary,
            ),
          ),
        ],
      ),
    ),
  );
}
