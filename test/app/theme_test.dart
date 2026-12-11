import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/app/theme/app_theme.dart';
import 'package:klan_driver/app/theme/brand_palette.dart';
import 'package:klan_driver/app/theme/display_settings.dart';
import 'package:klan_driver/features/performance/domain/measure.dart';

double _luminance(Color color) {
  double channel(double value) => value <= 0.03928
      ? value / 12.92
      : pow((value + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final lighter = max(first, second);
  final darker = min(first, second);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  const palettes = {
    'light': BrandPalette.light,
    'dark': BrandPalette.dark,
    'high contrast': BrandPalette.highContrast,
  };

  for (final entry in palettes.entries) {
    group('${entry.key} palette', () {
      final palette = entry.value;

      test('body text is readable on page and card', () {
        expect(
          _contrast(palette.text, palette.background),
          greaterThanOrEqualTo(7),
        );
        expect(
          _contrast(palette.text, palette.surface),
          greaterThanOrEqualTo(7),
        );
        expect(
          _contrast(palette.muted, palette.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(palette.muted, palette.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('the main button is readable', () {
        expect(
          _contrast(palette.onPrimary, palette.primary),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('status colours are readable on their own background', () {
        for (final tone in [
          StatusTone.good,
          StatusTone.warning,
          StatusTone.bad,
        ]) {
          final style = palette.tone(tone);
          expect(
            _contrast(style.foreground, style.background),
            greaterThanOrEqualTo(4.5),
            reason: '$tone in ${entry.key}',
          );
          expect(
            _contrast(style.foreground, palette.surface),
            greaterThanOrEqualTo(4.5),
            reason: '$tone on card in ${entry.key}',
          );
        }
      });

      test('the score card text is readable on brand purple', () {
        expect(
          _contrast(palette.onPurple, palette.purple),
          greaterThanOrEqualTo(7),
        );
        expect(
          _contrast(palette.mutedOnPurple, palette.purple),
          greaterThanOrEqualTo(7),
        );
      });
    });
  }

  test('every status has its own icon so colour is never the only signal', () {
    final icons = {
      for (final tone in StatusTone.values)
        BrandPalette.light.tone(tone).icon.codePoint,
    };
    expect(icons.length, StatusTone.values.length);
  });

  test('automatic theme follows the phone, other choices ignore it', () {
    const auto = DisplaySettings(theme: ThemeChoice.auto);
    expect(paletteFor(auto, Brightness.dark).brightness, Brightness.dark);
    expect(paletteFor(auto, Brightness.light).brightness, Brightness.light);
    const light = DisplaySettings();
    expect(paletteFor(light, Brightness.dark).brightness, Brightness.light);
  });

  test('high contrast wins over the chosen theme', () {
    const settings = DisplaySettings(
      theme: ThemeChoice.dark,
      highContrast: true,
    );
    expect(
      paletteFor(settings, Brightness.light).outline,
      BrandPalette.highContrast.outline,
    );
  });

  test('larger text sizes grow the touch targets', () {
    expect(TextSize.normal.minTarget, 48);
    expect(TextSize.large.minTarget, 56);
    expect(TextSize.extraLarge.minTarget, 64);
    expect(TextSize.normal.buttonHeight, 52);
  });

  test('the theme carries the palette and metrics', () {
    final theme = buildTheme(BrandPalette.light, TextSize.large);
    expect(theme.extension<BrandPalette>(), isNotNull);
    expect(theme.extension<AppMetrics>()?.minTarget, 56);
    expect(theme.textTheme.bodyMedium?.fontSize, 16);
    expect(theme.textTheme.bodySmall?.fontSize, 14);
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Onest');
  });

  test('unknown saved settings fall back to the defaults', () {
    expect(ThemeChoice.parse(null), ThemeChoice.light);
    expect(ThemeChoice.parse('purple'), ThemeChoice.light);
    expect(TextSize.parse('huge'), TextSize.normal);
    expect(ThemeChoice.parse('dark'), ThemeChoice.dark);
    expect(TextSize.parse('extraLarge'), TextSize.extraLarge);
  });
}
