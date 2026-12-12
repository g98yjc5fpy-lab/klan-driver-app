import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/app/theme/display_settings.dart';

void main() {
  test('copyWith changes only what it is given', () {
    const base = DisplaySettings();
    expect(base.protectScreen, isTrue);
    final changed = base.copyWith(protectScreen: false);
    expect(changed.protectScreen, isFalse);
    expect(changed.theme, base.theme);
    expect(changed.textSize, base.textSize);
    expect(changed.highContrast, base.highContrast);
    final other = base.copyWith(highContrast: true, textSize: TextSize.large);
    expect(other.protectScreen, isTrue);
    expect(other.highContrast, isTrue);
    expect(other.textSize, TextSize.large);
  });

  test('settings with the same values are equal', () {
    expect(const DisplaySettings(), const DisplaySettings());
    expect(
      const DisplaySettings().copyWith(protectScreen: false),
      isNot(const DisplaySettings()),
    );
  });
}
