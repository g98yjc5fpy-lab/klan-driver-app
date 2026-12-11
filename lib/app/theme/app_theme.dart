import 'package:flutter/material.dart';

import 'brand_palette.dart';
import 'display_settings.dart';

@immutable
class AppMetrics extends ThemeExtension<AppMetrics> {
  const AppMetrics({
    required this.minTarget,
    required this.buttonHeight,
    required this.iconSize,
    required this.pagePadding,
  });

  factory AppMetrics.forSize(TextSize size) => AppMetrics(
    minTarget: size.minTarget,
    buttonHeight: size.buttonHeight,
    iconSize: 24,
    pagePadding: 20,
  );

  final double minTarget;
  final double buttonHeight;
  final double iconSize;
  final double pagePadding;

  @override
  AppMetrics copyWith({double? minTarget}) => AppMetrics(
    minTarget: minTarget ?? this.minTarget,
    buttonHeight: buttonHeight,
    iconSize: iconSize,
    pagePadding: pagePadding,
  );

  @override
  AppMetrics lerp(ThemeExtension<AppMetrics>? other, double t) =>
      other is AppMetrics && t >= 0.5 ? other : this;
}

extension BrandContext on BuildContext {
  BrandPalette get palette => Theme.of(this).extension<BrandPalette>()!;

  AppMetrics get metrics => Theme.of(this).extension<AppMetrics>()!;
}

BrandPalette paletteFor(DisplaySettings settings, Brightness platform) {
  if (settings.highContrast) return BrandPalette.highContrast;
  return switch (settings.theme) {
    ThemeChoice.light => BrandPalette.light,
    ThemeChoice.dark => BrandPalette.dark,
    ThemeChoice.auto =>
      platform == Brightness.dark ? BrandPalette.dark : BrandPalette.light,
  };
}

const String brandFont = 'Onest';

ThemeData buildTheme(BrandPalette palette, TextSize size) {
  final metrics = AppMetrics.forSize(size);
  final base = TextStyle(
    fontFamily: brandFont,
    color: palette.text,
    height: 1.3,
  );
  final textTheme = TextTheme(
    displayLarge: base.copyWith(fontSize: 56, fontWeight: FontWeight.w700),
    headlineLarge: base.copyWith(fontSize: 30, fontWeight: FontWeight.w700),
    headlineMedium: base.copyWith(fontSize: 24, fontWeight: FontWeight.w700),
    titleLarge: base.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
    titleMedium: base.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
    bodyLarge: base.copyWith(fontSize: 18, fontWeight: FontWeight.w400),
    bodyMedium: base.copyWith(fontSize: 16, fontWeight: FontWeight.w400),
    bodySmall: base.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: palette.muted,
    ),
    labelLarge: base.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
    labelMedium: base.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
  );

  final scheme = ColorScheme(
    brightness: palette.brightness,
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    primaryContainer: palette.primaryContainer,
    onPrimaryContainer: palette.onPrimaryContainer,
    secondary: palette.purple,
    onSecondary: palette.onPurple,
    error: palette.bad,
    onError: palette.background,
    surface: palette.surface,
    onSurface: palette.text,
    onSurfaceVariant: palette.muted,
    outline: palette.outline,
    outlineVariant: palette.outline,
  );

  final border = BorderSide(color: palette.outline, width: palette.borderWidth);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );
  final buttonSize = Size(metrics.minTarget, metrics.buttonHeight);

  return ThemeData(
    useMaterial3: true,
    fontFamily: brandFont,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    canvasColor: palette.background,
    textTheme: textTheme,
    extensions: [palette, metrics],
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: NoSplash.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeUpwardsPageTransitionsBuilder()},
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        side: border,
        textStyle: textTheme.labelLarge,
        foregroundColor: palette.text,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
        foregroundColor: palette.primary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: border,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: border,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: palette.primary,
          width: palette.borderWidth + 1,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: palette.bad,
          width: palette.borderWidth + 1,
        ),
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: palette.brightness == Brightness.dark
          ? const Color(0xFFF5F5F7)
          : palette.text,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: palette.brightness == Brightness.dark
            ? const Color(0xFF1A151E)
            : palette.background,
      ),
      actionTextColor: palette.brightness == Brightness.dark
          ? const Color(0xFF00709F)
          : const Color(0xFF5CD6FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(
      color: palette.outline,
      thickness: palette.borderWidth,
      space: palette.borderWidth,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      indicatorColor: palette.primaryContainer,
      height: metrics.minTarget + 24,
      labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
      iconTheme: WidgetStatePropertyAll(
        IconThemeData(size: metrics.iconSize, color: palette.text),
      ),
    ),
  );
}
