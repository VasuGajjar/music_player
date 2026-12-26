import 'package:flutter/material.dart';

/// The design's type scale, mapped onto Material's text roles.
abstract final class AppTextStyles {
  static const fontFamily = 'Schibsted Grotesk';

  static TextTheme textTheme({
    required Color primary,
    required Color secondary,
  }) {
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.35,
      double tracking = 0,
      Color? color,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: tracking * size,
      leadingDistribution: TextLeadingDistribution.even,
      color: color ?? primary,
    );

    return TextTheme(
      // Join screen title.
      displaySmall: style(40, .w700, height: 1.05, tracking: -0.03),
      // Song title in the player.
      headlineLarge: style(30, .w700, height: 1.1, tracking: -0.025),
      // Screen titles.
      headlineMedium: style(28, .w700, tracking: -0.02),
      // Sheet titles.
      headlineSmall: style(22, .w700, tracking: -0.015),
      // Section headings.
      titleLarge: style(20, .w700, tracking: -0.01),
      // Library rows and mood cards.
      titleMedium: style(16, .w600),
      // Song titles and setting names.
      titleSmall: style(15, .w600),
      // Artist in the player.
      bodyLarge: style(17, .w500),
      bodyMedium: style(15, .w400),
      // Secondary lines under a title.
      bodySmall: style(14, .w400, color: secondary),
      // Buttons.
      labelLarge: style(15, .w600),
      // Home tiles and player captions.
      labelMedium: style(14, .w600),
      // Tab names.
      labelSmall: style(12, .w600),
    );
  }
}
