import '../error/failure.dart';
import '../network/api_client.dart';
import '../network/retry_policy.dart';
import 'cache_store.dart';
import 'cached.dart';

class CachedFetcher {
  CachedFetcher({
    required ApiClient api,
    required CacheStore cache,
    DateTime Function()? now,
  }) : _api = api,
       _cache = cache,
       _now = now ?? DateTime.now;

  final ApiClient _api;
  final CacheStore _cache;
  final DateTime Function() _now;

  Future<CacheEntry?> cached(String key) => _readSafely(key);

  Future<Cached<T>> refreshParsed<T>({
    required String key,
    required String path,
    required T Function(String body) parse,
    Map<String, String>? query,
    RetryPolicy retry = const RetryPolicy(),
  }) async {
    final entry = await refresh(
      key: key,
      path: path,
      query: query,
      retry: retry,
    );
    try {
      return Cached(value: parse(entry.body), fetchedAt: entry.fetchedAt);
    } on UnreadableResponse {
      final again = await refresh(
        key: key,
        path: path,
        query: query,
        retry: retry,
        ignoreStored: true,
      );
      return Cached(value: parse(again.body), fetchedAt: again.fetchedAt);
    }
  }

  Future<CacheEntry> refresh({
    required String key,
    required String path,
    Map<String, String>? query,
    RetryPolicy retry = const RetryPolicy(),
    bool ignoreStored = false,
  }) async {
    final stored = ignoreStored ? null : await _readSafely(key);
    final response = await _api.get(
      path,
      query: query,
      etag: stored?.etag,
      retry: retry,
    );
    if (response.notModified && stored != null) {
      final renewed = stored.touched(_now());
      await _writeSafely(renewed);
      return renewed;
    }
    final fresh = CacheEntry(
      key: key,
      body: response.body,
      etag: response.etag,
      fetchedAt: _now(),
    );
    await _writeSafely(fresh);
    return fresh;
  }

  Future<CacheEntry?> _readSafely(String key) async {
    try {
      return await _cache.read(key);
    } on Object {
      return null;
    }
  }

  Future<void> _writeSafely(CacheEntry entry) async {
    try {
      await _cache.write(entry);
    } on Object {
      return;
    }
  }
}
