import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/network/api_client.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/core/storage/cache_store.dart';
import 'package:klan_driver/core/storage/cached_fetcher.dart';
import 'package:klan_driver/features/auth/data/session_manager.dart';
import 'package:klan_driver/features/auth/domain/session_tokens.dart';
import 'package:klan_driver/features/performance/data/performance_repository.dart';
import 'package:klan_driver/features/performance/domain/area.dart';
import 'package:klan_driver/features/records/data/records_repository.dart';
import 'package:klan_driver/features/records/domain/area_record.dart';

import '../../support/memory_cache_store.dart';
import '../../support/memory_session_store.dart';

Map<String, Object?> _measure(String key, double value) => {
  'key': key,
  'label': key,
  'value': value,
  'unit': 'percent',
  'target': 0.9,
  'direction': 'higher_is_better',
  'band': {'level': 'good', 'label': 'Good'},
  'bands': [
    {'level': 'good', 'from': 0.9},
    {'level': 'poor', 'from': null},
  ],
  'notice': null,
};

String _performanceBody() => jsonEncode({
  'data': {
    'period': {'from': '2026-11-01', 'to': '2026-11-30'},
    'overall': _measure('overall.score', 0.82),
    'areas': [
      {
        'area': 'deliveries',
        'measures': [_measure('deliveries.on_time', 0.94)],
      },
    ],
  },
  'meta': {'data_as_of': '2026-12-10T21:00:00+03:00'},
});

String _recordsBody() => jsonEncode({
  'data': [
    {
      'id': 'r1',
      'day': '2026-11-29',
      'km': 120.5,
      'hours': 8,
      'trips': 3,
      'clocked_in': true,
    },
  ],
  'meta': {
    'page': 1,
    'pageSize': 10,
    'total': 25,
    'data_as_of': '2026-12-10T21:00:00+03:00',
  },
});

class _Stack {
  _Stack(MockClientHandler handler) {
    final transport = HttpTransport(
      client: MockClient(handler),
      config: ApiConfig.production,
      sleeper: (_) async {},
    );
    sessionStore.username = 'driver';
    sessionStore.tokens = SessionTokens(
      accessToken: 'access',
      refreshToken: 'refresh',
      accessExpiresAt: DateTime.now().add(const Duration(hours: 1)),
      sessionEndsAt: DateTime.now().add(const Duration(hours: 8)),
    );
    final session = SessionManager(transport: transport, store: sessionStore);
    final fetcher = CachedFetcher(
      api: ApiClient(transport: transport, session: session),
      cache: cache,
    );
    performance = PerformanceRepository(fetcher);
    records = RecordsRepository(fetcher);
  }

  final MemorySessionStore sessionStore = MemorySessionStore();
  final MemoryCacheStore cache = MemoryCacheStore();
  late PerformanceRepository performance;
  late RecordsRepository records;
}

void main() {
  test('nothing is cached before the first load', () async {
    final stack = _Stack((_) async => http.Response('{}', 500));
    expect(await stack.performance.cachedPerformance(), isNull);
  });

  test('a loaded performance is stored with its etag and read back', () async {
    final stack = _Stack(
      (_) async =>
          http.Response(_performanceBody(), 200, headers: {'etag': 'v1'}),
    );
    final fresh = await stack.performance.refreshPerformance();
    expect(fresh.value.overall.value, 0.82);
    expect(fresh.value.period.from, '2026-11-01');
    expect(stack.cache.entries['performance']?.etag, 'v1');
    final cached = await stack.performance.cachedPerformance();
    expect(cached?.value.areas.single.area, Area.deliveries);
    expect(cached?.value.dataAsOf, isNotNull);
  });

  test('a repeat load sends the etag and keeps the body on 304', () async {
    String? sentEtag;
    var calls = 0;
    final stack = _Stack((request) async {
      calls++;
      sentEtag = request.headers['If-None-Match'];
      return calls == 1
          ? http.Response(_performanceBody(), 200, headers: {'etag': 'v1'})
          : http.Response('', 304);
    });
    await stack.performance.refreshPerformance();
    final again = await stack.performance.refreshPerformance();
    expect(sentEtag, 'v1');
    expect(again.value.overall.value, 0.82);
  });

  test('a failed refresh leaves the saved numbers untouched', () async {
    var calls = 0;
    final stack = _Stack((_) async {
      calls++;
      if (calls == 1) {
        return http.Response(_performanceBody(), 200, headers: {'etag': 'v1'});
      }
      throw const SocketException('down');
    });
    await stack.performance.refreshPerformance();
    await expectLater(
      stack.performance.refreshPerformance(),
      throwsA(isA<NoConnection>()),
    );
    final cached = await stack.performance.cachedPerformance();
    expect(cached?.value.overall.value, 0.82);
  });

  test('a damaged cache entry is treated as empty, not a crash', () async {
    final stack = _Stack((_) async => http.Response('{}', 500));
    stack.cache.entries['performance'] = CacheEntry(
      key: 'performance',
      body: '{"data":',
      fetchedAt: DateTime.now(),
    );
    expect(await stack.performance.cachedPerformance(), isNull);
  });

  test('an unreadable server reply is reported, not shown raw', () async {
    final stack = _Stack((_) async => http.Response('{"data":{}}', 200));
    await expectLater(
      stack.performance.refreshPerformance(),
      throwsA(isA<UnreadableResponse>()),
    );
  });

  test('records are fetched per area and page with the right query', () async {
    late Uri seen;
    final stack = _Stack((request) async {
      seen = request.url;
      return http.Response(_recordsBody(), 200, headers: {'etag': 'r1'});
    });
    const query = RecordsQuery(
      area: Area.driving,
      from: '2026-11-01',
      to: '2026-11-30',
      page: 2,
      pageSize: 25,
    );
    final page = await stack.records.refreshPage(query);
    expect(seen.path, '/test/v1/me/driving/records');
    expect(seen.queryParameters, {
      'page': '2',
      'pageSize': '25',
      'from': '2026-11-01',
      'to': '2026-11-30',
    });
    expect(page.value.items.single, isA<DrivingRecord>());
    expect(page.value.total, 25);
    expect(page.value.isLast, isFalse);
    expect(await stack.records.cachedPage(query), isNotNull);
    expect(await stack.records.cachedPage(query.pageAt(3)), isNull);
  });

  test('records without date filters send no from or to', () async {
    late Uri seen;
    final stack = _Stack((request) async {
      seen = request.url;
      return http.Response(_recordsBody(), 200);
    });
    await stack.records.refreshPage(const RecordsQuery(area: Area.driving));
    expect(seen.queryParameters.containsKey('from'), isFalse);
    expect(seen.queryParameters.containsKey('to'), isFalse);
  });

  test('performance is requested without date filters', () async {
    late Uri seen;
    final stack = _Stack((request) async {
      seen = request.url;
      return http.Response(_performanceBody(), 200);
    });
    await stack.performance.refreshPerformance();
    expect(seen.queryParameters, isEmpty);
  });
}
