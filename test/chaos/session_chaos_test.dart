import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/app/dependencies.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/core/storage/cache_store.dart';
import 'package:klan_driver/core/storage/resilient_cache_store.dart';
import 'package:klan_driver/features/auth/data/session_manager.dart';
import 'package:klan_driver/features/auth/data/session_store.dart';
import 'package:klan_driver/features/auth/domain/session_tokens.dart';

import '../support/fake_api.dart';
import '../support/live_payload.dart';
import '../support/memory_cache_store.dart';
import '../support/memory_session_store.dart';
import '../support/recording_privacy.dart';
import '../support/test_dependencies.dart';

class _BrokenSessionStore implements SessionStore {
  @override
  Future<SessionTokens?> readTokens() async => throw StateError('keystore');

  @override
  Future<void> writeTokens(SessionTokens tokens) async =>
      throw StateError('keystore');

  @override
  Future<void> clearTokens() async {}

  @override
  Future<SessionTokens?> readPendingLogout() async =>
      throw StateError('keystore');

  @override
  Future<void> writePendingLogout(SessionTokens tokens) async =>
      throw StateError('keystore');

  @override
  Future<void> clearPendingLogout() async {}

  @override
  Future<String?> readUsername() async => throw StateError('keystore');

  @override
  Future<void> writeUsername(String username) async {}

  @override
  Future<void> clearAll() async {}
}

class _BrokenCache implements CacheStore {
  @override
  Future<CacheEntry?> read(String key) async => throw StateError('disk');

  @override
  Future<void> write(CacheEntry entry) async => throw StateError('disk full');

  @override
  Future<void> clearEntries() async => throw StateError('disk');

  @override
  Future<String?> readSetting(String key) async => throw StateError('disk');

  @override
  Future<void> writeSetting(String key, String value) async =>
      throw StateError('disk full');

  @override
  Future<void> clearAll() async => throw StateError('disk');
}

SessionTokens _tokens({Duration access = const Duration(minutes: 10)}) =>
    SessionTokens(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
      accessExpiresAt: DateTime.now().add(access),
      sessionEndsAt: DateTime.now().add(const Duration(days: 3)),
    );

void main() {
  group('the phone misbehaves', () {
    test('a broken keystore at launch means signed out, not a crash', () async {
      final app = await AppDependencies.create(
        cache: MemoryCacheStore(),
        sessionStore: _BrokenSessionStore(),
        client: MockClient((_) async => tokenResponse()),
        config: ApiConfig.production,
        sleeper: (_) async {},
        privacy: RecordingPrivacy(),
      );
      expect(app.session.status.value, SessionStatus.signedOut);
    });

    test('a full disk does not throw fresh numbers away', () async {
      final api = FakeApi()..performance = liveShapedBody();
      final store = MemorySessionStore()..tokens = _tokens();
      final app = await AppDependencies.create(
        cache: ResilientCacheStore(_BrokenCache()),
        sessionStore: store,
        client: MockClient(api.handler),
        config: ApiConfig.production,
        sleeper: (_) async {},
        privacy: RecordingPrivacy(),
      );
      final fresh = await app.performance.refreshPerformance();
      expect(fresh.value.overall.value, 91);
    });

    test('signing out still works when the disk refuses to wipe', () async {
      final store = MemorySessionStore()..tokens = _tokens();
      final app = await AppDependencies.create(
        cache: _BrokenCache(),
        sessionStore: store,
        client: MockClient((_) async => http.Response('', 204)),
        config: ApiConfig.production,
        sleeper: (_) async {},
        privacy: RecordingPrivacy(),
      );
      await app.auth.signOut();
      expect(store.tokens, isNull);
      expect(app.session.status.value, SessionStatus.signedOut);
    });
  });

  group('the network misbehaves', () {
    test(
      'a hung logout does not trap the driver on the settings page',
      () async {
        final store = MemorySessionStore()..tokens = _tokens();
        final manager = SessionManager(
          transport: HttpTransport(
            client: MockClient((_) => Completer<http.Response>().future),
            config: ApiConfig.production,
            sleeper: (_) async {},
          ),
          store: store,
          logoutPatience: const Duration(milliseconds: 50),
        );
        await manager.signOut().timeout(const Duration(seconds: 2));
        expect(store.tokens, isNull);
        expect(manager.status.value, SessionStatus.signedOut);
      },
    );

    test('a captive portal page is a bad signal, not a bad app', () async {
      final transport = HttpTransport(
        client: MockClient(
          (_) async => http.Response(
            '<html>Please log in to the Wi-Fi</html>',
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          ),
        ),
        config: ApiConfig.production,
        sleeper: (_) async {},
      );
      await expectLater(
        transport.send(const ApiRequest(method: 'GET', path: '/me')),
        throwsA(isA<NoConnection>()),
      );
    });

    test('redirects are never followed, so the token cannot leave', () async {
      late http.BaseRequest seen;
      final transport = HttpTransport(
        client: MockClient((request) async {
          seen = request;
          return http.Response('', 302, headers: {'location': 'http://evil'});
        }),
        config: ApiConfig.production,
        sleeper: (_) async {},
      );
      await expectLater(
        transport.send(
          const ApiRequest(method: 'GET', path: '/me', bearerToken: 't'),
        ),
        throwsA(isA<Unexpected>()),
      );
      expect(seen.followRedirects, isFalse);
    });

    test('a cached body that no longer parses heals itself on a 304', () async {
      final api = FakeApi()..performance = liveShapedBody();
      var calls = 0;
      final store = MemorySessionStore()..tokens = _tokens();
      final cache = MemoryCacheStore();
      cache.entries['performance'] = CacheEntry(
        key: 'performance',
        body: '{"data":{"broken":true}}',
        etag: 'W/"old"',
        fetchedAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      final app = await AppDependencies.create(
        cache: cache,
        sessionStore: store,
        client: MockClient((request) async {
          calls++;
          if (request.headers['If-None-Match'] == 'W/"old"') {
            return http.Response('', 304);
          }
          return api.handler(request);
        }),
        config: ApiConfig.production,
        sleeper: (_) async {},
        privacy: RecordingPrivacy(),
      );
      final fresh = await app.performance.refreshPerformance();
      expect(fresh.value.overall.value, 91);
      expect(calls, 2);
    });

    test('a spent refresh token ends the session once, quietly', () async {
      var refreshes = 0;
      final store = MemorySessionStore()
        ..tokens = _tokens(access: const Duration(seconds: -5));
      final manager = SessionManager(
        transport: HttpTransport(
          client: MockClient((request) async {
            refreshes++;
            return errorResponse(401, 'refresh_token_reused');
          }),
          config: ApiConfig.production,
          sleeper: (_) async {},
        ),
        store: store,
      );
      await Future.wait([
        for (var i = 0; i < 5; i++)
          manager.accessToken().then((_) {}, onError: (Object _) {}),
      ]);
      expect(refreshes, 1);
      expect(manager.status.value, SessionStatus.ended);
    });

    test('a lost refresh response never makes a second attempt', () async {
      var refreshes = 0;
      final store = MemorySessionStore()
        ..tokens = _tokens(access: const Duration(seconds: -5));
      final manager = SessionManager(
        transport: HttpTransport(
          client: MockClient((request) async {
            refreshes++;
            throw const SocketException('dropped');
          }),
          config: ApiConfig.production,
          sleeper: (_) async {},
        ),
        store: store,
      );
      await expectLater(manager.accessToken(), throwsA(isA<NoConnection>()));
      expect(refreshes, 1);
      expect(store.tokens, isNotNull);
      expect(manager.status.value, isNot(SessionStatus.ended));
    });
  });
}
