import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/network/api_client.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/features/auth/data/session_manager.dart';
import 'package:klan_driver/features/auth/domain/session_tokens.dart';

import '../../support/memory_session_store.dart';

http.Response _tokens({
  String access = 'access-2',
  String refresh = 'refresh-2',
  int expiresIn = 900,
  int refreshExpiresIn = 3600,
}) => http.Response(
  jsonEncode({
    'access_token': access,
    'token_type': 'Bearer',
    'expires_in': expiresIn,
    'refresh_token': refresh,
    'refresh_expires_in': refreshExpiresIn,
  }),
  200,
);

http.Response _error(int status, String code) => http.Response(
  '{"error":{"code":"$code","message":"Safe to show."}}',
  status,
);

class _Harness {
  _Harness(MockClientHandler handler, {DateTime? now}) {
    clock = now ?? DateTime.utc(2026, 12, 11, 8);
    transport = HttpTransport(
      client: MockClient(handler),
      config: ApiConfig.production,
      sleeper: (_) async {},
    );
    manager = SessionManager(
      transport: transport,
      store: store,
      now: () => clock,
    );
  }

  final MemorySessionStore store = MemorySessionStore();
  late DateTime clock;
  late HttpTransport transport;
  late SessionManager manager;

  void seed({
    DateTime? accessExpiresAt,
    DateTime? sessionEndsAt,
    String access = 'access-1',
    String refresh = 'refresh-1',
  }) {
    store.username = 'driver';
    store.tokens = SessionTokens(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt:
          accessExpiresAt ?? clock.add(const Duration(minutes: 10)),
      sessionEndsAt: sessionEndsAt ?? clock.add(const Duration(hours: 5)),
    );
  }
}

void main() {
  test('signing in stores the tokens and the username', () async {
    final harness = _Harness((_) async => _tokens(access: 'a', refresh: 'r'));
    await harness.manager.signIn('driver', 'secret');
    expect(harness.manager.status.value, SessionStatus.active);
    expect(harness.store.tokens?.refreshToken, 'r');
    expect(harness.store.username, 'driver');
  });

  test('a wrong password stores nothing', () async {
    final harness = _Harness((_) async => _error(401, 'invalid_credentials'));
    await expectLater(
      harness.manager.signIn('driver', 'nope'),
      throwsA(isA<InvalidCredentials>()),
    );
    expect(harness.store.tokens, isNull);
    expect(harness.manager.status.value, SessionStatus.signedOut);
  });

  test('a fresh access token is used without refreshing', () async {
    var calls = 0;
    final harness = _Harness((_) async {
      calls++;
      return _tokens();
    })..seed();
    expect(await harness.manager.accessToken(), 'access-1');
    expect(calls, 0);
  });

  test('an expiring access token is refreshed and saved first', () async {
    final harness = _Harness((_) async => _tokens());
    harness.seed(
      accessExpiresAt: harness.clock.add(const Duration(seconds: 5)),
    );
    expect(await harness.manager.accessToken(), 'access-2');
    expect(harness.store.tokens?.refreshToken, 'refresh-2');
  });

  test('many callers share one refresh', () async {
    var refreshes = 0;
    final harness = _Harness((_) async {
      refreshes++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return _tokens();
    });
    harness.seed(
      accessExpiresAt: harness.clock.subtract(const Duration(seconds: 1)),
    );
    final tokens = await Future.wait([
      harness.manager.accessToken(),
      harness.manager.accessToken(),
      harness.manager.accessToken(),
    ]);
    expect(refreshes, 1);
    expect(tokens.toSet(), {'access-2'});
  });

  test('a reused refresh token ends the session and clears tokens', () async {
    final harness = _Harness((_) async => _error(401, 'refresh_token_reused'));
    harness.seed(
      accessExpiresAt: harness.clock.subtract(const Duration(seconds: 1)),
    );
    await expectLater(
      harness.manager.accessToken(),
      throwsA(isA<SessionEnded>()),
    );
    expect(harness.manager.status.value, SessionStatus.ended);
    expect(harness.store.tokens, isNull);
    expect(harness.store.username, 'driver');
  });

  test('losing the signal while refreshing keeps the session', () async {
    var calls = 0;
    final harness = _Harness((_) async {
      calls++;
      throw const SocketException('down');
    });
    harness.seed(
      accessExpiresAt: harness.clock.subtract(const Duration(seconds: 1)),
    );
    await harness.manager.restore();
    await expectLater(
      harness.manager.accessToken(),
      throwsA(isA<NoConnection>()),
    );
    expect(calls, 1);
    expect(harness.manager.status.value, SessionStatus.active);
    expect(harness.store.tokens?.refreshToken, 'refresh-1');
  });

  test('a busy server while refreshing keeps the session', () async {
    final harness = _Harness((_) async => _error(503, 'unavailable'));
    harness.seed(
      accessExpiresAt: harness.clock.subtract(const Duration(seconds: 1)),
    );
    await harness.manager.restore();
    await expectLater(
      harness.manager.accessToken(),
      throwsA(isA<ServiceUnavailable>()),
    );
    expect(harness.manager.status.value, SessionStatus.active);
    expect(harness.store.tokens?.refreshToken, 'refresh-1');
  });

  test(
    'a clock that says the session is over is checked with the server',
    () async {
      final paths = <String>[];
      final harness = _Harness((request) async {
        paths.add(request.url.path);
        return _error(401, 'invalid_refresh_token');
      });
      harness.seed(
        sessionEndsAt: harness.clock.subtract(const Duration(seconds: 1)),
      );
      await expectLater(
        harness.manager.accessToken(),
        throwsA(isA<SessionEnded>()),
      );
      expect(paths, ['/test/v1/auth/refresh']);
      expect(harness.manager.status.value, SessionStatus.ended);
      expect(harness.store.tokens, isNull);
    },
  );

  test(
    'a wrong phone clock does not end a session the server still has',
    () async {
      final harness = _Harness((_) async => _tokens(refreshExpiresIn: 7200));
      harness.seed(
        sessionEndsAt: harness.clock.subtract(const Duration(days: 2)),
      );
      await harness.manager.restore();
      expect(await harness.manager.accessToken(), 'access-2');
      expect(harness.manager.status.value, SessionStatus.active);
      expect(
        harness.store.tokens?.sessionEndsAt,
        harness.clock.add(const Duration(hours: 2)),
      );
    },
  );

  test(
    'a clock that says the session is over never signs anyone out offline',
    () async {
      final harness = _Harness(
        (_) async => throw const SocketException('down'),
      );
      harness.seed(
        sessionEndsAt: harness.clock.subtract(const Duration(hours: 3)),
      );
      await harness.manager.restore();
      await expectLater(
        harness.manager.accessToken(),
        throwsA(isA<NoConnection>()),
      );
      expect(harness.manager.status.value, SessionStatus.active);
      expect(harness.store.tokens?.refreshToken, 'refresh-1');
    },
  );

  test('restore reports the right status on launch', () async {
    final signedOut = _Harness((_) async => _tokens());
    await signedOut.manager.restore();
    expect(signedOut.manager.status.value, SessionStatus.signedOut);

    final active = _Harness((_) async => _tokens())..seed();
    await active.manager.restore();
    expect(active.manager.status.value, SessionStatus.active);

    final lapsed = _Harness((_) async => _tokens());
    lapsed.seed(sessionEndsAt: lapsed.clock.subtract(const Duration(hours: 1)));
    await lapsed.manager.restore();
    expect(lapsed.manager.status.value, SessionStatus.active);
    expect(lapsed.store.tokens, isNotNull);

    final ended = _Harness((_) async => _tokens());
    ended.store.username = 'driver';
    await ended.manager.restore();
    expect(ended.manager.status.value, SessionStatus.ended);
  });

  test(
    'signing out clears everything even when the server is unreachable',
    () async {
      final harness = _Harness((_) async => throw const SocketException('down'))
        ..seed();
      await harness.manager.signOut();
      expect(harness.store.tokens, isNull);
      expect(harness.store.username, isNull);
      expect(harness.manager.status.value, SessionStatus.signedOut);
    },
  );

  test(
    'signing out with an old access token refreshes it before closing the session',
    () async {
      final calls = <String>[];
      final harness = _Harness((request) async {
        calls.add('${request.url.path} ${request.headers['Authorization']}');
        if (request.url.path.endsWith('/auth/refresh')) return _tokens();
        return http.Response('', 204);
      });
      harness.seed(
        accessExpiresAt: harness.clock.subtract(const Duration(minutes: 5)),
      );
      await harness.manager.signOut();
      expect(calls, [
        '/test/v1/auth/refresh null',
        '/test/v1/auth/logout Bearer access-2',
      ]);
      expect(harness.store.pendingLogout, isNull);
      expect(harness.store.tokens, isNull);
    },
  );

  group('closing a session that could not be closed when signing out', () {
    test(
      'signing out with no signal keeps only what is needed to close it later',
      () async {
        final harness = _Harness(
          (_) async => throw const SocketException('down'),
        )..seed();
        await harness.manager.signOut();
        expect(harness.store.tokens, isNull);
        expect(harness.store.username, isNull);
        expect(harness.store.pendingLogout?.refreshToken, 'refresh-1');
      },
    );

    test(
      'it is closed the next time there is a signal, then forgotten',
      () async {
        final calls = <String>[];
        final harness = _Harness((request) async {
          calls.add('${request.url.path} ${request.headers['Authorization']}');
          return http.Response('', 204);
        });
        harness.store.pendingLogout = SessionTokens(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
          accessExpiresAt: harness.clock.add(const Duration(minutes: 5)),
          sessionEndsAt: harness.clock.add(const Duration(days: 2)),
        );
        await harness.manager.endLeftoverSession();
        expect(calls, ['/test/v1/auth/logout Bearer access-1']);
        expect(harness.store.pendingLogout, isNull);
      },
    );

    test('an old access token is swapped first', () async {
      final calls = <String>[];
      final harness = _Harness((request) async {
        calls.add('${request.url.path} ${request.headers['Authorization']}');
        if (request.url.path.endsWith('/auth/refresh')) return _tokens();
        return http.Response('', 204);
      });
      harness.store.pendingLogout = SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: harness.clock.subtract(const Duration(minutes: 30)),
        sessionEndsAt: harness.clock.add(const Duration(days: 2)),
      );
      await harness.manager.endLeftoverSession();
      expect(calls, [
        '/test/v1/auth/refresh null',
        '/test/v1/auth/logout Bearer access-2',
      ]);
      expect(harness.store.pendingLogout, isNull);
    });

    test('still no signal keeps it for another try', () async {
      final harness = _Harness(
        (_) async => throw const SocketException('down'),
      );
      harness.store.pendingLogout = SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: harness.clock.add(const Duration(minutes: 5)),
        sessionEndsAt: harness.clock.add(const Duration(days: 2)),
      );
      await harness.manager.endLeftoverSession();
      expect(harness.store.pendingLogout, isNotNull);
    });

    test('a session the server already ended is forgotten', () async {
      final harness = _Harness(
        (_) async => _error(401, 'invalid_refresh_token'),
      );
      harness.store.pendingLogout = SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: harness.clock.subtract(const Duration(minutes: 30)),
        sessionEndsAt: harness.clock.add(const Duration(days: 2)),
      );
      await harness.manager.endLeftoverSession();
      expect(harness.store.pendingLogout, isNull);
    });

    test(
      'one that has run out by itself is forgotten without calling the server',
      () async {
        var calls = 0;
        final harness = _Harness((_) async {
          calls++;
          return http.Response('', 204);
        });
        harness.store.pendingLogout = SessionTokens(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
          accessExpiresAt: harness.clock.subtract(const Duration(days: 5)),
          sessionEndsAt: harness.clock.subtract(const Duration(days: 1)),
        );
        await harness.manager.endLeftoverSession();
        expect(calls, 0);
        expect(harness.store.pendingLogout, isNull);
      },
    );

    test('the old session is closed before the new sign in is made', () async {
      final calls = <String>[];
      final harness = _Harness((request) async {
        calls.add(request.url.path);
        if (request.url.path.endsWith('/auth/login')) return _tokens();
        return http.Response('', 204);
      });
      harness.store.pendingLogout = SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: harness.clock.add(const Duration(minutes: 5)),
        sessionEndsAt: harness.clock.add(const Duration(days: 2)),
      );
      await harness.manager.signIn('driver', 'secret');
      expect(calls, ['/test/v1/auth/logout', '/test/v1/auth/login']);
      expect(harness.store.pendingLogout, isNull);
    });

    test('opening the app with a signal closes it in the background', () async {
      final calls = <String>[];
      final harness = _Harness((request) async {
        calls.add(request.url.path);
        return http.Response('', 204);
      });
      harness.store.pendingLogout = SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: harness.clock.add(const Duration(minutes: 5)),
        sessionEndsAt: harness.clock.add(const Duration(days: 2)),
      );
      await harness.manager.restore();
      await harness.manager.endLeftoverSession();
      expect(calls, ['/test/v1/auth/logout']);
      expect(harness.store.pendingLogout, isNull);
    });

    test(
      'a refresh that lands after signing out does not bring the session back',
      () async {
        final slow = Completer<http.Response>();
        final harness = _Harness((request) {
          if (request.url.path.endsWith('/auth/refresh')) return slow.future;
          return Future.value(http.Response('', 204));
        });
        harness.seed(
          accessExpiresAt: harness.clock.subtract(const Duration(seconds: 1)),
        );
        final stray = harness.manager.accessToken();
        final failure = expectLater(stray, throwsA(isA<SessionEnded>()));
        await harness.manager.signOut();
        slow.complete(_tokens());
        await failure;
        expect(harness.store.tokens, isNull);
      },
    );
  });

  test(
    'a rejected access token is refreshed once and the call retried',
    () async {
      final paths = <String>[];
      final harness = _Harness((request) async {
        paths.add('${request.url.path} ${request.headers['Authorization']}');
        if (request.url.path.endsWith('/auth/refresh')) return _tokens();
        if (request.headers['Authorization'] == 'Bearer access-1') {
          return _error(401, 'unauthorized');
        }
        return http.Response('{"data":{}}', 200);
      })..seed();
      final client = ApiClient(
        transport: harness.transport,
        session: harness.manager,
      );
      final response = await client.get('/me');
      expect(response.statusCode, 200);
      expect(paths, [
        '/test/v1/me Bearer access-1',
        '/test/v1/auth/refresh null',
        '/test/v1/me Bearer access-2',
      ]);
    },
  );

  test('a second rejection after refreshing ends the session', () async {
    final harness = _Harness((request) async {
      if (request.url.path.endsWith('/auth/refresh')) return _tokens();
      return _error(401, 'unauthorized');
    })..seed();
    final client = ApiClient(
      transport: harness.transport,
      session: harness.manager,
    );
    await expectLater(client.get('/me'), throwsA(isA<SessionEnded>()));
  });

  test(
    'after an explicit sign out a stray request does not mark the session ended',
    () async {
      final harness = _Harness((_) async => http.Response('{}', 204))..seed();
      await harness.manager.restore();
      await harness.manager.signOut();
      await expectLater(
        harness.manager.accessToken(),
        throwsA(isA<SessionEnded>()),
      );
      expect(harness.manager.status.value, SessionStatus.signedOut);
    },
  );
}
