import 'package:flutter/material.dart';

import '../../../domain/models/cover_style.dart';
import '../theme/theme_context.dart';
import 'cover_art.dart';
import 'screen_scroll_view.dart';

/// A titled row of covers that scrolls sideways, off the edge of the screen.
class Shelf extends StatelessWidget {
  const Shelf({required this.title, required this.items, super.key});

  final String title;
  final List<ShelfItem> items;

  @override
  Widget build(BuildContext context) {
    final inset = EdgeInsets.symmetric(horizontal: context.screenInset);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Padding(
          padding: inset,
          child: Semantics(
            header: true,
            child: Text(title, style: context.text.titleLarge),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: inset,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: items,
          ),
        ),
      ],
    );
  }
}

class ShelfItem extends StatelessWidget {
  const ShelfItem({
    required this.cover,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.artworkUrl,
    this.isRound = false,
  });

  static const _size = 148.0;

  final CoverStyle cover;
  final String? artworkUrl;

  /// Whether the cover is a circle, as for artists.
  final bool isRound;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _size,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverArt(
            style: cover,
            artworkUrl: artworkUrl,
            size: _size,
            radius: isRound ? _size / 2 : 6,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleSmall,
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall,
          ),
        ],
      ),
    ),
  );
}
