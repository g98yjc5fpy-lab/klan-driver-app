class CacheEntry {
  const CacheEntry({
    required this.key,
    required this.body,
    required this.fetchedAt,
    this.etag,
  });

  final String key;
  final String body;
  final DateTime fetchedAt;
  final String? etag;

  CacheEntry touched(DateTime at) =>
      CacheEntry(key: key, body: body, fetchedAt: at, etag: etag);
}

abstract interface class CacheStore {
  Future<CacheEntry?> read(String key);

  Future<void> write(CacheEntry entry);

  Future<void> clearEntries();

  Future<String?> readSetting(String key);

  Future<void> writeSetting(String key, String value);

  Future<void> clearAll();
}
