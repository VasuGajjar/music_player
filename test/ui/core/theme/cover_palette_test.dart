import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/ui/core/theme/cover_palette.dart';

void main() {
  for (final style in CoverStyle.values) {
    test('${style.name}: ink is readable on its background', () {
      final palette = CoverPalette.of(style);
      final a = palette.ink.computeLuminance();
      final b = palette.background.computeLuminance();
      final contrast = (max(a, b) + 0.05) / (min(a, b) + 0.05);

      expect(contrast, greaterThanOrEqualTo(4.5));
    });
  }
}
