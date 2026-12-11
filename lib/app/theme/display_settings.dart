import 'package:flutter/material.dart';

enum ThemeChoice {
  light('Light'),
  dark('Dark'),
  auto('Match my phone');

  const ThemeChoice(this.label);

  final String label;

  static ThemeChoice parse(String? raw) {
    for (final choice in values) {
      if (choice.name == raw) return choice;
    }
    return light;
  }
}

enum TextSize {
  normal('Normal', 1.0, 48, 52),
  large('Large', 1.15, 56, 56),
  extraLarge('Extra large', 1.3, 64, 64);

  const TextSize(this.label, this.factor, this.minTarget, this.buttonHeight);

  final String label;
  final double factor;
  final double minTarget;
  final double buttonHeight;

  static TextSize parse(String? raw) {
    for (final size in values) {
      if (size.name == raw) return size;
    }
    return normal;
  }
}

@immutable
class DisplaySettings {
  const DisplaySettings({
    this.theme = ThemeChoice.light,
    this.textSize = TextSize.normal,
    this.highContrast = false,
    this.protectScreen = true,
  });

  final ThemeChoice theme;
  final TextSize textSize;
  final bool highContrast;
  final bool protectScreen;

  DisplaySettings copyWith({
    ThemeChoice? theme,
    TextSize? textSize,
    bool? highContrast,
    bool? protectScreen,
  }) => DisplaySettings(
    theme: theme ?? this.theme,
    textSize: textSize ?? this.textSize,
    highContrast: highContrast ?? this.highContrast,
    protectScreen: protectScreen ?? this.protectScreen,
  );

  @override
  bool operator ==(Object other) =>
      other is DisplaySettings &&
      other.theme == theme &&
      other.textSize == textSize &&
      other.highContrast == highContrast &&
      other.protectScreen == protectScreen;

  @override
  int get hashCode => Object.hash(theme, textSize, highContrast, protectScreen);
}
