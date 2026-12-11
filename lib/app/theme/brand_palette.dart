import 'package:flutter/material.dart';

import '../../features/performance/domain/measure.dart';

class ToneStyle {
  const ToneStyle({
    required this.foreground,
    required this.background,
    required this.icon,
    required this.fallbackWord,
  });

  final Color foreground;
  final Color background;
  final IconData icon;
  final String fallbackWord;
}

@immutable
class BrandPalette extends ThemeExtension<BrandPalette> {
  const BrandPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.outline,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.good,
    required this.goodBackground,
    required this.warning,
    required this.warningBackground,
    required this.bad,
    required this.badBackground,
    required this.purple,
    required this.onPurple,
    required this.mutedOnPurple,
    required this.borderWidth,
    required this.brightness,
  });

  static const light = BrandPalette(
    background: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF0EDF3),
    outline: Color(0xFFCDC3D3),
    text: Color(0xFF1A151E),
    muted: Color(0xFF4B4451),
    primary: Color(0xFF00709F),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFC3E8FF),
    onPrimaryContainer: Color(0xFF003A59),
    good: Color(0xFF1A6B35),
    goodBackground: Color(0xFFE8F5ED),
    warning: Color(0xFF9A4208),
    warningBackground: Color(0xFFFFF3E8),
    bad: Color(0xFFBA1A1A),
    badBackground: Color(0xFFFFDAD6),
    purple: Color(0xFF522870),
    onPurple: Color(0xFFFFFFFF),
    mutedOnPurple: Color(0xFFE7D6F5),
    borderWidth: 1,
    brightness: Brightness.light,
  );

  static const dark = BrandPalette(
    background: Color(0xFF1A151E),
    surface: Color(0xFF241E29),
    surfaceAlt: Color(0xFF2E2733),
    outline: Color(0xFF3B3343),
    text: Color(0xFFF5F5F7),
    muted: Color(0xFFB5AEC0),
    primary: Color(0xFF00BDFD),
    onPrimary: Color(0xFF1A151E),
    primaryContainer: Color(0xFF003A59),
    onPrimaryContainer: Color(0xFFC3E8FF),
    good: Color(0xFF4ADE95),
    goodBackground: Color(0xFF12362A),
    warning: Color(0xFFFFA24A),
    warningBackground: Color(0xFF3D2A12),
    bad: Color(0xFFFF7A7A),
    badBackground: Color(0xFF3F1D22),
    purple: Color(0xFF522870),
    onPurple: Color(0xFFFFFFFF),
    mutedOnPurple: Color(0xFFE7D6F5),
    borderWidth: 1,
    brightness: Brightness.dark,
  );

  static const highContrast = BrandPalette(
    background: Color(0xFF000000),
    surface: Color(0xFF0A0A0A),
    surfaceAlt: Color(0xFF1A1A1A),
    outline: Color(0xFFFFFFFF),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFFE8E8E8),
    primary: Color(0xFF5CD6FF),
    onPrimary: Color(0xFF000000),
    primaryContainer: Color(0xFF000000),
    onPrimaryContainer: Color(0xFF5CD6FF),
    good: Color(0xFF6BFFB0),
    goodBackground: Color(0xFF000000),
    warning: Color(0xFFFFC266),
    warningBackground: Color(0xFF000000),
    bad: Color(0xFFFF9E9E),
    badBackground: Color(0xFF000000),
    purple: Color(0xFF3A1654),
    onPurple: Color(0xFFFFFFFF),
    mutedOnPurple: Color(0xFFFFFFFF),
    borderWidth: 2,
    brightness: Brightness.dark,
  );

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color outline;
  final Color text;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color good;
  final Color goodBackground;
  final Color warning;
  final Color warningBackground;
  final Color bad;
  final Color badBackground;
  final Color purple;
  final Color onPurple;
  final Color mutedOnPurple;
  final double borderWidth;
  final Brightness brightness;

  ToneStyle tone(StatusTone tone) => switch (tone) {
    StatusTone.good => ToneStyle(
      foreground: good,
      background: goodBackground,
      icon: Icons.check_circle_outline,
      fallbackWord: 'Good',
    ),
    StatusTone.warning => ToneStyle(
      foreground: warning,
      background: warningBackground,
      icon: Icons.warning_amber_rounded,
      fallbackWord: 'Needs work',
    ),
    StatusTone.bad => ToneStyle(
      foreground: bad,
      background: badBackground,
      icon: Icons.report_outlined,
      fallbackWord: 'Behind target',
    ),
    StatusTone.unknown => ToneStyle(
      foreground: muted,
      background: surfaceAlt,
      icon: Icons.remove_circle_outline,
      fallbackWord: 'No status',
    ),
  };

  @override
  BrandPalette copyWith({Color? primary}) => BrandPalette(
    background: background,
    surface: surface,
    surfaceAlt: surfaceAlt,
    outline: outline,
    text: text,
    muted: muted,
    primary: primary ?? this.primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    good: good,
    goodBackground: goodBackground,
    warning: warning,
    warningBackground: warningBackground,
    bad: bad,
    badBackground: badBackground,
    purple: purple,
    onPurple: onPurple,
    mutedOnPurple: mutedOnPurple,
    borderWidth: borderWidth,
    brightness: brightness,
  );

  @override
  BrandPalette lerp(ThemeExtension<BrandPalette>? other, double t) =>
      other is BrandPalette && t >= 0.5 ? other : this;
}
