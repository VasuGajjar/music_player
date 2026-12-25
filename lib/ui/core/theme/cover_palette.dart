import 'dart:ui';

import '../../../domain/models/cover_style.dart';

/// The colours a cover lends to the screens built around it.
class CoverPalette {
  const CoverPalette._(this.background, this.ink);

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
}
