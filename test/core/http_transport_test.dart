import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/core/network/retry_policy.dart';

const _get = ApiRequest(method: 'GET', path: '/me');

HttpTransport _transport(MockClientHandler handler, {List<Duration>? sleeps}) =>
    HttpTransport(
      client: MockClient(handler),
      config: ApiConfig.production,
      sleeper: (duration) async => sleeps?.add(duration),
    );

http.Response _error(int status, String code, {Map<String, String>? headers}) =>
    http.Response(
      '{"error":{"code":"$code","message":"Safe to show."}}',
      status,
      headers: headers ?? const {},
    );

void main() {
  test('returns the response and exposes the etag', () async {
    final transport = _transport(
      (_) async => http.Response('{"data":{}}', 200, headers: {'etag': 'a1'}),
    );
    final response = await transport.send(_get);
    expect(response.statusCode, 200);
    expect(response.etag, 'a1');
    expect(response.notModified, isFalse);
  });

  test('treats 304 as not modified', () async {
    final transport = _transport((_) async => http.Response('', 304));
    expect((await transport.send(_get)).notModified, isTrue);
  });

  test('sends the bearer token and If-None-Match', () async {
    late http.BaseRequest seen;
    final transport = _transport((request) async {
      seen = request;
      return http.Response('{}', 200);
    });
    await transport.send(
      const ApiRequest(
        method: 'GET',
        path: '/me',
        bearerToken: 'abc',
        ifNoneMatch: 'tag',
      ),
    );
    expect(seen.headers['Authorization'], 'Bearer abc');
    expect(seen.headers['If-None-Match'], 'tag');
    expect(seen.url.path, '/test/v1/me');
  });

  test('retries 503 with growing waits then gives up', () async {
    var calls = 0;
    final sleeps = <Duration>[];
    final transport = _transport((_) async {
      calls++;
      return _error(503, 'unavailable');
    }, sleeps: sleeps);
    await expectLater(transport.send(_get), throwsA(isA<ServiceUnavailable>()));
    expect(calls, 3);
    expect(sleeps, hasLength(2));
    expect(sleeps[1] >= sleeps[0], isTrue);
  });

  test('recovers when a retry succeeds', () async {
    var calls = 0;
    final transport = _transport((_) async {
      calls++;
      return calls < 2 ? _error(503, 'unavailable') : http.Response('{}', 200);
    });
    expect((await transport.send(_get)).statusCode, 200);
    expect(calls, 2);
  });

  test('does not retry when the policy is none', () async {
    var calls = 0;
    final transport = _transport((_) async {
      calls++;
      return _error(503, 'unavailable');
    });
    await expectLater(
      transport.send(_get, retry: RetryPolicy.none),
      throwsA(isA<ServiceUnavailable>()),
    );
    expect(calls, 1);
  });

  test('waits for a short Retry-After then retries', () async {
    var calls = 0;
    final sleeps = <Duration>[];
    final transport = _transport((_) async {
      calls++;
      return calls == 1
          ? _error(429, 'rate_limited', headers: {'retry-after': '3'})
          : http.Response('{}', 200);
    }, sleeps: sleeps);
    await transport.send(_get);
    expect(sleeps, [const Duration(seconds: 3)]);
  });

  test('surfaces a long Retry-After instead of waiting', () async {
    var calls = 0;
    final transport = _transport((_) async {
      calls++;
      return _error(429, 'rate_limited', headers: {'retry-after': '120'});
    });
    await expectLater(
      transport.send(_get),
      throwsA(
        isA<RateLimited>().having(
          (failure) => failure.retryAfter,
          'retryAfter',
          const Duration(seconds: 120),
        ),
      ),
    );
    expect(calls, 1);
  });

  test('maps wrong credentials, ended sessions and rejected tokens', () async {
    Future<Object?> failureFor(int status, String code) async {
      final transport = _transport((_) async => _error(status, code));
      try {
        await transport.send(_get, retry: RetryPolicy.none);
      } on Failure catch (failure) {
        return failure;
      }
      return null;
    }

    expect(
      await failureFor(401, 'invalid_credentials'),
      isA<InvalidCredentials>(),
    );
    expect(await failureFor(401, 'refresh_token_reused'), isA<SessionEnded>());
    expect(await failureFor(401, 'invalid_refresh_token'), isA<SessionEnded>());
    expect(await failureFor(401, 'unauthorized'), isA<AccessTokenRejected>());
    expect(await failureFor(403, 'forbidden'), isA<AccountForbidden>());
    expect(await failureFor(404, 'not_found'), isA<NotFound>());
    expect(await failureFor(400, 'invalid_request'), isA<BadRequest>());
  });

  test('maps a dropped connection to no connection and retries it', () async {
    var calls = 0;
    final transport = _transport((_) async {
      calls++;
      throw const SocketException('down');
    });
    await expectLater(transport.send(_get), throwsA(isA<NoConnection>()));
    expect(calls, 3);
  });

  test('can refuse to retry network failures', () async {
    var calls = 0;
    final transport = _transport((_) async {
      calls++;
      throw const SocketException('down');
    });
    await expectLater(
      transport.send(_get, retry: RetryPolicy.serverRespondedOnly),
      throwsA(isA<NoConnection>()),
    );
    expect(calls, 1);
  });

  test('maps a certificate problem to a secure connection failure', () async {
    final transport = _transport((_) async {
      throw const HandshakeException('bad certificate');
    });
    await expectLater(
      transport.send(_get),
      throwsA(isA<SecureConnectionFailed>()),
    );
  });

  test('maps a timeout', () async {
    final transport = HttpTransport(
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      }),
      config: ApiConfig(
        baseUrl: Uri(scheme: 'https', host: 'example.test', path: '/v1'),
        requestTimeout: const Duration(milliseconds: 20),
      ),
      sleeper: (_) async {},
    );
    await expectLater(
      transport.send(_get, retry: RetryPolicy.none),
      throwsA(isA<RequestTimedOut>()),
    );
  });

  test('reports an unreadable body as unreadable', () async {
    final transport = _transport((_) async => http.Response('not json', 200));
    final response = await transport.send(_get);
    expect(response.jsonObject, throwsA(isA<UnreadableResponse>()));
  });
}
