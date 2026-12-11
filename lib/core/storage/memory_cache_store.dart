import 'cache_store.dart';

class InMemoryCacheStore implements CacheStore {
  final Map<String, CacheEntry> _entries = {};
  final Map<String, String> _settings = {};

  @override
  Future<CacheEntry?> read(String key) async => _entries[key];

  @override
  Future<void> write(CacheEntry entry) async => _entries[entry.key] = entry;

  @override
  Future<void> clearEntries() async => _entries.clear();

  @override
  Future<String?> readSetting(String key) async => _settings[key];

  @override
  Future<void> writeSetting(String key, String value) async =>
      _settings[key] = value;

  @override
  Future<void> clearAll() async {
    _entries.clear();
    _settings.clear();
  }
}
