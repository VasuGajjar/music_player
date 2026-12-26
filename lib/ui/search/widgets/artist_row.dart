import 'package:flutter/material.dart';

import '../../../domain/models/artist.dart';
import '../../artist/open_artist.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/screen_scroll_view.dart';

/// An artist in a list. Tap to open their profile.
class ArtistRow extends StatelessWidget {
  const ArtistRow({required this.artist, super.key});

  static const _photoSize = 56.0;

  final Artist artist;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.openArtist(artist.id),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.screenInset,
        vertical: 8,
      ),
      child: Row(
        spacing: 12,
        children: [
          CoverArt(
            style: artist.cover,
            artworkUrl: artist.artworkUrl,
            size: _photoSize,
            radius: _photoSize / 2,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  artist.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                if (artist.description.isNotEmpty)
                  Text(
                    artist.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
