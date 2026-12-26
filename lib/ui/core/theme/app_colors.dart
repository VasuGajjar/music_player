import 'package:flutter/material.dart';

/// Design colours that have no role in Material's [ColorScheme].
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.muted,
    required this.hintOnLight,
    required this.switchOff,
    required this.progressTrack,
    required this.avatars,
  });

  static const dark = AppColors(
    muted: Color(0xFFA8A29A),
    hintOnLight: Color(0xFF5F5952),
    switchOff: Color(0xFF8A847C),
    progressTrack: Color(0xFF45413D),
    avatars: [
      Color(0xFFF2B441),
      Color(0xFFE9A0A8),
      Color(0xFFC9BFCB),
      Color(0xFFE07A58),
    ],
  );

  /// Inactive tabs and input hints.
  final Color muted;
  final Color hintOnLight;
  final Color switchOff;
  final Color progressTrack;

  /// Member avatars: the owner's first, then friends in turn.
  final List<Color> avatars;

  @override
  AppColors copyWith({
    Color? muted,
    Color? hintOnLight,
    Color? switchOff,
    Color? progressTrack,
    List<Color>? avatars,
  }) => AppColors(
    muted: muted ?? this.muted,
    hintOnLight: hintOnLight ?? this.hintOnLight,
    switchOff: switchOff ?? this.switchOff,
    progressTrack: progressTrack ?? this.progressTrack,
    avatars: avatars ?? this.avatars,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      muted: Color.lerp(muted, other.muted, t)!,
      hintOnLight: Color.lerp(hintOnLight, other.hintOnLight, t)!,
      switchOff: Color.lerp(switchOff, other.switchOff, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      avatars: t < 0.5 ? avatars : other.avatars,
    );
  }
}
