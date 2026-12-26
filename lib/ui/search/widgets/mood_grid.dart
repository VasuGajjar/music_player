import 'package:flutter/material.dart';

import '../../../domain/models/mood.dart';
import '../../core/theme/cover_palette.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/two_column_grid.dart';

class MoodGrid extends StatelessWidget {
  const MoodGrid({required this.moods, required this.onPick, super.key});

  final List<Mood> moods;
  final ValueChanged<Mood> onPick;

  @override
  Widget build(BuildContext context) => TwoColumnGrid(
    gap: 10,
    children: [
      for (final mood in moods)
        _MoodCard(mood: mood, onTap: () => onPick(mood)),
    ],
  );
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({required this.mood, required this.onTap});

  final Mood mood;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = CoverPalette.of(mood.cover);
    return Material(
      color: palette.background,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Stack(
            children: [
              Positioned(
                right: -10,
                bottom: -14,
                child: CoverArt(
                  style: mood.cover,
                  size: 88,
                  showBackground: false,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Text(
                  mood.name,
                  style: context.text.titleMedium!.copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
