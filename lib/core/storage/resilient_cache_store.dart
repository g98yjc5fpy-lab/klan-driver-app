import 'cache_store.dart';

class ResilientCacheStore implements CacheStore {
  ResilientCacheStore(this._inner);

  final CacheStore _inner;

  @override
  Future<CacheEntry?> read(String key) async {
    try {
      return await _inner.read(key);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(CacheEntry entry) async {
    try {
      await _inner.write(entry);
    } on Object {
      return;
    }
  }

  @override
  Future<String?> readSetting(String key) async {
    try {
      return await _inner.readSetting(key);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeSetting(String key, String value) async {
    try {
      await _inner.writeSetting(key, value);
    } on Object {
      return;
    }
  }

  @override
  Future<void> clearEntries() => _inner.clearEntries();

  @override
  Future<void> clearAll() => _inner.clearAll();
}
