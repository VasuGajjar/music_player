import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// A rounded text button. The design uses it at two sizes: 44 px in rows of
/// actions, and [PillButton.large] as a sheet's or screen's main action.
class PillButton extends StatelessWidget {
  const PillButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.background,
    this.foreground,
    this.padding = 18,
    this.selected,
  }) : _large = false;

  const PillButton.large({
    required this.label,
    required this.onPressed,
    super.key,
    this.background,
    this.foreground,
  }) : padding = 18,
       selected = null,
       _large = true;

  final String label;
  final VoidCallback onPressed;

  /// Defaults to the raised surface colour.
  final Color? background;
  final Color? foreground;
  final double padding;

  /// Set for buttons that switch something, so screen readers say its state.
  final bool? selected;
  final bool _large;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background ?? context.colors.surfaceContainer,
        foregroundColor: foreground ?? context.colors.onSurface,
        minimumSize: _large ? const Size.fromHeight(54) : const Size(44, 44),
        padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
        shape: const StadiumBorder(),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        textStyle: _large
            ? context.text.titleMedium!.copyWith(fontWeight: FontWeight.w700)
            : context.text.labelLarge,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    return selected == null
        ? button
        : MergeSemantics(
            child: Semantics(selected: selected, child: button),
          );
  }
}
