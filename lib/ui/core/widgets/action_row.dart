import 'package:flutter/material.dart';

import '../../../domain/models/cover_style.dart';
import '../theme/theme_context.dart';
import 'cover_art.dart';

/// A song or playlist in a sheet, with the one thing a tap does to it.
class ActionRow extends StatelessWidget {
  const ActionRow({
    required this.cover,
    required this.artworkUrl,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.action,
  });

  final CoverStyle cover;
  final String? artworkUrl;
  final String title;
  final String subtitle;

  /// A word for what a tap does, or did. Null where that goes without saying.
  final String? action;

  /// Null when there is nothing left to do.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        spacing: 12,
        children: [
          CoverArt(style: cover, artworkUrl: artworkUrl, size: 44, radius: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                Text(subtitle, style: context.text.bodySmall),
              ],
            ),
          ),
          if (action case final action?)
            Text(
              action,
              style: context.text.titleSmall!.copyWith(
                color: onTap == null
                    ? context.colors.onSurfaceVariant
                    : context.colors.primary,
              ),
            ),
        ],
      ),
    ),
  );
}
