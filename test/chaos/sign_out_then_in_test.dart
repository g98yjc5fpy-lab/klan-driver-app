import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/core/network/api_client.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/features/auth/data/session_manager.dart';

import '../support/memory_session_store.dart';

class _Server {
  _Server({this.logoutRevokesEveryone = false, this.slowLogout = false});

  final bool logoutRevokesEveryone;
  final bool slowLogout;
  final Set<String> liveAccess = {};
  final Map<String, String> refreshToAccess = {};
  int counter = 0;
  int logouts = 0;

  http.Response tokens() {
    counter++;
    final access = 'a$counter';
    final refresh = 'r$counter';
    liveAccess.add(access);
    refreshToAccess[refresh] = access;
    return http.Response(
      jsonEncode({
        'access_token': access,
        'token_type': 'Bearer',
        'expires_in': 600,
        'refresh_token': refresh,
        'refresh_expires_in': 345600,
      }),
      200,
    );
  }

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    final bearer = (request.headers['Authorization'] ?? '').replaceFirst(
      'Bearer ',
      '',
    );
    if (path.endsWith('/auth/login')) return tokens();
    if (path.endsWith('/auth/refresh')) {
      final used = (jsonDecode(request.body) as Map)['refresh_token'] as String;
      if (!refreshToAccess.containsKey(used)) {
        return http.Response(
          '{"error":{"code":"invalid_refresh_token","message":"x"}}',
          401,
        );
      }
      refreshToAccess.remove(used);
      return tokens();
    }
    if (path.endsWith('/auth/logout')) {
      logouts++;
      if (slowLogout && logouts == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      if (!liveAccess.contains(bearer)) {
        return http.Response(
          '{"error":{"code":"unauthorized","message":"x"}}',
          401,
        );
      }
      if (logoutRevokesEveryone) {
        liveAccess.clear();
        refreshToAccess.clear();
      } else {
        liveAccess.remove(bearer);
      }
      return http.Response('', 204);
    }
    if (!liveAccess.contains(bearer)) {
      return http.Response(
        '{"error":{"code":"unauthorized","message":"x"}}',
        401,
      );
    }
    return http.Response('{"data":{}}', 200);
  }
}

Future<void> _signOutThenSignIn(_Server server) async {
  final store = MemorySessionStore();
  final transport = HttpTransport(
    client: MockClient(server.handle),
    config: ApiConfig.production,
    sleeper: (_) async {},
  );
  final manager = SessionManager(
    transport: transport,
    store: store,
    logoutPatience: const Duration(milliseconds: 100),
  );
  final client = ApiClient(transport: transport, session: manager);
  await manager.signIn('driver', 'x');
  expect((await client.get('/me')).statusCode, 200);
  await manager.signOut();
  await manager.signIn('driver', 'x');
  await Future<void>.delayed(const Duration(milliseconds: 600));
  expect((await client.get('/me')).statusCode, 200);
}

void main() {
  test(
    'signing in again after signing out works',
    () => _signOutThenSignIn(_Server()),
  );
  test(
    'signing in again works when the first sign out was slow',
    () => _signOutThenSignIn(_Server(slowLogout: true)),
  );
  test(
    'signing in again works when a logout ends every session of the driver',
    () => _signOutThenSignIn(_Server(logoutRevokesEveryone: true)),
  );
  test(
    'signing in again works when a slow logout ends every session of the driver',
    () => _signOutThenSignIn(
      _Server(logoutRevokesEveryone: true, slowLogout: true),
    ),
  );
}
