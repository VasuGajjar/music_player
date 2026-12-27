import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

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
    return CoverPalette._ofScheme(scheme);
  }

  /// The same from a picture's [pixels], as 0xAARRGGBB. Works without a screen,
  /// where Flutter may not be able to read a picture.
  static Future<CoverPalette> fromPixels(Uint32List pixels) async {
    // What ColorScheme.fromImageProvider does with them.
    final colours = await QuantizerCelebi().quantize(pixels, 128);
    final seed = Score.score(colours.colorToCount, desired: 1).first;
    return CoverPalette._ofScheme(
      ColorScheme.fromSeed(seedColor: Color(seed), brightness: Brightness.dark),
    );
  }

  CoverPalette._ofScheme(ColorScheme scheme)
    : this._(scheme.primaryContainer, scheme.onPrimaryContainer);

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
