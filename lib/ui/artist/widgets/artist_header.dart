import 'package:flutter/material.dart';

import '../../../domain/models/artist.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';

class ArtistHeader extends StatelessWidget {
  const ArtistHeader({required this.artist, super.key});

  static const _photoSize = 132.0;

  final Artist artist;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 16,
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
          spacing: 6,
          children: [
            Semantics(
              header: true,
              child: Text(
                artist.name,
                style: context.text.headlineMedium!.copyWith(height: 1.1),
              ),
            ),
            if (artist.description.isNotEmpty)
              Text(artist.description, style: context.text.bodySmall),
          ],
        ),
      ),
    ],
  );
}
