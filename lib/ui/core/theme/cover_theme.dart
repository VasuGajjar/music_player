import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/cover_style.dart';
import 'cover_palette.dart';

/// Repaints everything below it in a cover's colours.
class CoverTheme extends StatelessWidget {
  const CoverTheme({required this.style, required this.child, super.key});

  final CoverStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = CoverPalette.of(style);
    final text = theme.textTheme.apply(
      bodyColor: palette.ink,
      displayColor: palette.ink,
    );
    return Theme(
      data: theme.copyWith(
        textTheme: text,
        iconTheme: IconThemeData(color: palette.ink),
        textButtonTheme: TextButtonThemeData(
          style: theme.textButtonTheme.style!.copyWith(
            foregroundColor: WidgetStatePropertyAll(palette.ink),
            overlayColor: WidgetStatePropertyAll(
              palette.ink.withValues(alpha: 0.1),
            ),
          ),
        ),
      ),
      child: DefaultTextStyle(style: text.bodyMedium!, child: child),
    );
  }

  /// Status bar icons that stand out against the cover's background.
  static SystemUiOverlayStyle overlayFor(CoverStyle style) =>
      ThemeData.estimateBrightnessForColor(CoverPalette.of(style).background) ==
          Brightness.light
      ? SystemUiOverlayStyle.dark
      : SystemUiOverlayStyle.light;
}
