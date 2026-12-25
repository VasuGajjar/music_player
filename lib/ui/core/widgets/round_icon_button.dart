import 'package:flutter/material.dart';

import 'app_icon.dart';

/// A circular icon button. [label] is what screen readers say, and shows on
/// long press.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
    this.size = 44,
    this.iconSize = 20,
    this.background,
    this.foreground,
    this.selected,
    this.busy = false,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;

  /// Transparent when null.
  final Color? background;

  /// Defaults to the surrounding [IconTheme]'s colour.
  final Color? foreground;

  /// Set for buttons that switch something, so screen readers say its state.
  final bool? selected;

  /// Draws a turning ring around the icon.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final color = foreground ?? IconTheme.of(context).color!;
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      isSelected: selected,
      style: IconButton.styleFrom(
        backgroundColor: background,
        foregroundColor: color,
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: busy
          ? Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.square(
                  dimension: size - 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: color,
                    semanticsLabel: 'Loading',
                  ),
                ),
                AppIcon(icon, size: iconSize, color: color),
              ],
            )
          : AppIcon(icon, size: iconSize, color: color),
    );
  }
}
