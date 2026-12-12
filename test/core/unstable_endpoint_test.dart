import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/network/api_config.dart';
import 'package:klan_driver/core/network/http_transport.dart';
import 'package:klan_driver/core/network/retry_policy.dart';

const _unstable = ApiRequest(method: 'GET', path: '/me/performance/unstable');

http.Response _unavailable() => http.Response(
  '{"error":{"code":"unavailable","message":"Safe to show."}}',
  503,
);

HttpTransport _transport(
  MockClientHandler handler, {
  List<Duration>? sleeps,
  Duration timeout = const Duration(seconds: 15),
}) => HttpTransport(
  client: MockClient(handler),
  config: ApiConfig(
    baseUrl: Uri(scheme: 'https', host: 'example.test', path: '/test/v1'),
    requestTimeout: timeout,
  ),
  sleeper: (duration) async => sleeps?.add(duration),
);

void main() {
  test('503 twice then an answer recovers on its own', () async {
    var calls = 0;
    final sleeps = <Duration>[];
    final transport = _transport((_) async {
      calls++;
      if (calls < 3) return _unavailable();
      return http.Response('{"data":{}}', 200, headers: {'etag': 'W/"u1"'});
    }, sleeps: sleeps);
    final response = await transport.send(_unstable);
    expect(response.statusCode, 200);
    expect(response.etag, 'W/"u1"');
    expect(calls, 3);
    expect(sleeps, hasLength(2));
  });

  test('503 every time ends as a calm service failure', () async {
    final transport = _transport((_) async => _unavailable());
    await expectLater(
      transport.send(_unstable),
      throwsA(isA<ServiceUnavailable>()),
    );
  });

  test('a very slow answer ends as a timeout', () async {
    final transport = _transport((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      return http.Response('{}', 200);
    }, timeout: const Duration(milliseconds: 20));
    await expectLater(
      transport.send(_unstable, retry: RetryPolicy.none),
      throwsA(isA<RequestTimedOut>()),
    );
  });
}
