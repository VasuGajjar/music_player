import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/cover_style.dart';

/// The colours a cover lends to the screens built around it.
@immutable
class CoverPalette {
  const CoverPalette._(this.background, this.ink);

  /// Drawn from a picture, dark enough to sit in a dark app.
  static Future<CoverPalette> from(ImageProvider picture) async {
    final scheme = await ColorScheme.fromImageProvider(
      provider: picture,
      brightness: Brightness.dark,
    );
    return CoverPalette._(scheme.primaryContainer, scheme.onPrimaryContainer);
  }

  factory CoverPalette.of(CoverStyle style) => switch (style) {
    .lanterns => const CoverPalette._(Color(0xFFF2B441), Color(0xFF1A1208)),
    .ferry => const CoverPalette._(Color(0xFFE4DFD3), Color(0xFF1C1A17)),
    .radio => const CoverPalette._(Color(0xFFE07A58), Color(0xFF170906)),
    .storey => const CoverPalette._(Color(0xFF3A2430), Color(0xFFF6E9E4)),
    .salt => const CoverPalette._(Color(0xFFE9A0A8), Color(0xFF240F14)),
    .bus => const CoverPalette._(Color(0xFF5A2A22), Color(0xFFFBEFE6)),
    .sunset => const CoverPalette._(Color(0xFFC9BFCB), Color(0xFF1A141C)),
    .record => const CoverPalette._(Color(0xFFCFC2A6), Color(0xFF1E1812)),
  };

  final Color background;

  /// Text and icons on [background].
  final Color ink;

  /// Status bar icons that stand out against [background].
  SystemUiOverlayStyle get overlay =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.light
      ? SystemUiOverlayStyle.dark
      : SystemUiOverlayStyle.light;
}
