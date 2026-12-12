import 'package:klan_driver/core/storage/cache_store.dart';

class MemoryCacheStore implements CacheStore {
  final Map<String, CacheEntry> entries = {};
  final Map<String, String> settings = {};

  @override
  Future<CacheEntry?> read(String key) async => entries[key];

  @override
  Future<void> write(CacheEntry entry) async => entries[entry.key] = entry;

  @override
  Future<void> clearEntries() async => entries.clear();

  @override
  Future<String?> readSetting(String key) async => settings[key];

  @override
  Future<void> writeSetting(String key, String value) async =>
      settings[key] = value;

  @override
  Future<void> clearAll() async {
    entries.clear();
    settings.clear();
  }
}
