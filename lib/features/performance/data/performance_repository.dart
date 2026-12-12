import 'dart:convert';

import '../../../core/error/failure.dart';
import '../../../core/storage/cached.dart';
import '../../../core/storage/cached_fetcher.dart';
import '../domain/driver.dart';
import '../domain/performance.dart';

Map<String, dynamic> decodeJsonObject(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
  } on FormatException {
    throw const UnreadableResponse();
  }
  throw const UnreadableResponse();
}

class PerformanceRepository {
  PerformanceRepository(this._fetcher);

  static const performanceKey = 'performance';
  static const driverKey = 'me';

  final CachedFetcher _fetcher;

  Future<Cached<Performance>?> cachedPerformance() async => readCached(
    await _fetcher.cached(performanceKey),
    Performance.fromJson,
    decodeJsonObject,
  );

  Future<Cached<Performance>> refreshPerformance() async {
    return _fetcher.refreshParsed(
      key: performanceKey,
      path: '/me/performance',
      parse: (body) => Performance.fromJson(decodeJsonObject(body)),
    );
  }

  Future<Cached<Driver>?> cachedDriver() async => readCached(
    await _fetcher.cached(driverKey),
    Driver.fromJson,
    decodeJsonObject,
  );

  Future<Cached<Driver>> refreshDriver() async {
    return _fetcher.refreshParsed(
      key: driverKey,
      path: '/me',
      parse: (body) => Driver.fromJson(decodeJsonObject(body)),
    );
  }
}
