import '../../../app/theme/display_settings.dart';
import '../../../core/storage/cache_store.dart';

class DisplaySettingsStore {
  DisplaySettingsStore(this._cache);

  static const _theme = 'display.theme';
  static const _textSize = 'display.textSize';
  static const _highContrast = 'display.highContrast';
  static const _protectScreen = 'privacy.protectScreen';
  static const _guideSeen = 'guide.seen';

  final CacheStore _cache;

  Future<DisplaySettings> load() async => DisplaySettings(
    theme: ThemeChoice.parse(await _cache.readSetting(_theme)),
    textSize: TextSize.parse(await _cache.readSetting(_textSize)),
    highContrast: await _cache.readSetting(_highContrast) == 'true',
    protectScreen: await _cache.readSetting(_protectScreen) != 'false',
  );

  Future<void> save(DisplaySettings settings) async {
    await _cache.writeSetting(_theme, settings.theme.name);
    await _cache.writeSetting(_textSize, settings.textSize.name);
    await _cache.writeSetting(_highContrast, '${settings.highContrast}');
    await _cache.writeSetting(_protectScreen, '${settings.protectScreen}');
  }

  Future<bool> guideSeen() async =>
      await _cache.readSetting(_guideSeen) == 'true';

  Future<void> markGuideSeen() => _cache.writeSetting(_guideSeen, 'true');
}
