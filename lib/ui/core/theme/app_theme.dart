import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static const _background = Color(0xFF121110);
  static const _surface = Color(0xFF242220);

  /// For what lies on a sheet, which is [_surface] itself.
  static const _raisedSurface = Color(0xFF3A3632);
  static const _text = Color(0xFFF5F1EA);
  static const _secondaryText = Color(0xFFB8B2A9);
  static const _accent = Color(0xFFF2B441);

  static const _colors = ColorScheme.dark(
    primary: _accent,
    onPrimary: _background,
    secondary: _accent,
    onSecondary: _background,
    surface: _background,
    onSurface: _text,
    onSurfaceVariant: _secondaryText,
    surfaceContainer: _surface,
    surfaceContainerHigh: _raisedSurface,
    inverseSurface: _text,
    onInverseSurface: _background,
  );

  static final dark = _build();

  static ThemeData _build() {
    final text = AppTextStyles.textTheme(
      primary: _text,
      secondary: _secondaryText,
    );
    return ThemeData(
      colorScheme: _colors,
      scaffoldBackgroundColor: _background,
      fontFamily: AppTextStyles.fontFamily,
      textTheme: text,
      iconTheme: const IconThemeData(color: _text),
      extensions: const [AppColors.dark],
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _accent,
          textStyle: text.labelLarge,
          minimumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _surface,
        modalBackgroundColor: _surface,
        modalBarrierColor: Color(0xA8000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? _accent
              : AppColors.dark.switchOff,
        ),
        thumbColor: const WidgetStatePropertyAll(_background),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        // An invisible thumb icon keeps the "off" thumb full size, as designed.
        thumbIcon: const WidgetStatePropertyAll(
          Icon(Icons.circle, color: Colors.transparent),
        ),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
