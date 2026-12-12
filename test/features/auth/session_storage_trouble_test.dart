import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/features/auth/data/session_manager.dart';
import 'package:klan_driver/features/auth/domain/session_tokens.dart';

import '../../support/memory_session_store.dart';

class _TroubledStore extends MemorySessionStore {
  bool forgetsWhatWasWritten = false;
  bool failsToWrite = false;
  bool failsToClearAll = false;

  @override
  Future<SessionTokens?> readTokens() async =>
      forgetsWhatWasWritten ? null : tokens;

  @override
  Future<void> writeTokens(SessionTokens value) async {
    if (failsToWrite) throw StateError('storage');
    await super.writeTokens(value);
  }

  @override
  Future<void> writeUsername(String value) async {
    if (failsToWrite) throw StateError('storage');
    await super.writeUsername(value);
  }

  @override
  Future<void> clearAll() async {
    if (failsToClearAll) throw StateError('storage');
    await super.clearAll();
  }
}

http.Response _tokens(String access) => http.Response(
  jsonEncode({
    'access_token': access,
    'token_type': 'Bearer',
    'expires_in': 600,
    'refresh_token': 'refresh-$access',
    'refresh_expires_in': 345600,
  }),
  200,
);

SessionManager _manager(_TroubledStore store, {List<String>? calls}) {
  final transport = HttpTransport(
    client: MockClient((request) async {
      calls?.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('/auth/logout')) {
        return http.Response('', 204);
      }
      return _tokens('access-1');
    }),
    config: ApiConfig.production,
    sleeper: (_) async {},
  );
  return SessionManager(
    transport: transport,
    store: store,
    now: () => DateTime.utc(2026, 12, 12, 8),
  );
}

void main() {
  test(
    'a phone that forgets saved tokens does not end a new sign-in',
    () async {
      final store = _TroubledStore()..forgetsWhatWasWritten = true;
      final manager = _manager(store);
      await manager.signIn('driver', 'secret');
      expect(await manager.accessToken(), 'access-1');
      expect(manager.status.value, SessionStatus.active);
    },
  );

  test('a phone that cannot save tokens still lets the driver in', () async {
    final store = _TroubledStore()..failsToWrite = true;
    final manager = _manager(store);
    await manager.signIn('driver', 'secret');
    expect(manager.status.value, SessionStatus.active);
    expect(await manager.accessToken(), 'access-1');
  });

  test(
    'signing out finishes even when the saved data will not clear',
    () async {
      final store = _TroubledStore();
      final manager = _manager(store);
      await manager.signIn('driver', 'secret');
      store.failsToClearAll = true;
      await manager.signOut();
      expect(manager.status.value, SessionStatus.signedOut);
      expect(store.tokens, isNull);
    },
  );

  test('signing in again after signing out uses the new tokens', () async {
    final store = _TroubledStore();
    final manager = _manager(store);
    await manager.signIn('driver', 'secret');
    await manager.signOut();
    store.forgetsWhatWasWritten = true;
    await manager.signIn('driver', 'secret');
    expect(manager.status.value, SessionStatus.active);
    expect(await manager.accessToken(), 'access-1');
  });

  test('old numbers are cleared before the new session starts', () async {
    final store = _TroubledStore();
    final manager = _manager(store);
    final order = <String>[];
    manager.status.addListener(
      () => order.add('status ${manager.status.value}'),
    );
    await manager.signIn(
      'driver',
      'secret',
      beforeStart: () async => order.add('numbers cleared'),
    );
    expect(order, ['numbers cleared', 'status SessionStatus.active']);
  });
}
