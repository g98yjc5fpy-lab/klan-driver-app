import '../../features/auth/data/session_manager.dart';
import '../error/failure.dart';
import 'api_response.dart';
import 'http_transport.dart';
import 'retry_policy.dart';

class ApiClient {
  ApiClient({required HttpTransport transport, required SessionManager session})
    : _transport = transport,
      _session = session;

  final HttpTransport _transport;
  final SessionManager _session;

  Future<ApiResponse> get(
    String path, {
    Map<String, String>? query,
    String? etag,
    RetryPolicy retry = const RetryPolicy(),
  }) async {
    final token = await _session.accessToken();
    try {
      return await _transport.send(
        _request(path, query, etag, token),
        retry: retry,
      );
    } on AccessTokenRejected {
      final fresh = await _session.recoverFromRejection(token);
      try {
        return await _transport.send(
          _request(path, query, etag, fresh),
          retry: retry,
        );
      } on AccessTokenRejected {
        throw const SessionEnded();
      }
    }
  }

  ApiRequest _request(
    String path,
    Map<String, String>? query,
    String? etag,
    String token,
  ) => ApiRequest(
    method: 'GET',
    path: path,
    query: query,
    bearerToken: token,
    ifNoneMatch: etag,
  );
}
