import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../error/failure.dart';
import 'api_config.dart';
import 'api_response.dart';
import 'retry_policy.dart';

typedef Sleeper = Future<void> Function(Duration duration);

class ApiRequest {
  const ApiRequest({
    required this.method,
    required this.path,
    this.query,
    this.jsonBody,
    this.bearerToken,
    this.ifNoneMatch,
  });

  final String method;
  final String path;
  final Map<String, String>? query;
  final Map<String, Object?>? jsonBody;
  final String? bearerToken;
  final String? ifNoneMatch;
}

class HttpTransport {
  HttpTransport({
    required this.client,
    required this.config,
    Sleeper? sleeper,
    Random? random,
  }) : _sleeper = sleeper ?? ((duration) => Future<void>.delayed(duration)),
       _random = random ?? Random();

  final http.Client client;
  final ApiConfig config;
  final Sleeper _sleeper;
  final Random _random;

  Future<ApiResponse> send(
    ApiRequest request, {
    RetryPolicy retry = const RetryPolicy(),
  }) async {
    var attempt = 0;
    while (true) {
      attempt++;
      try {
        return await _sendOnce(request);
      } on Failure catch (failure) {
        if (!retry.allowsRetryAfter(failure, attempt)) rethrow;
        await _sleeper(retry.delayFor(failure, attempt, _random));
      }
    }
  }

  Future<ApiResponse> _sendOnce(ApiRequest request) async {
    final outgoing =
        http.Request(
            request.method,
            config.resolve(request.path, request.query),
          )
          ..followRedirects = false
          ..headers['Accept'] = 'application/json';

    final bearer = request.bearerToken;
    if (bearer != null) outgoing.headers['Authorization'] = 'Bearer $bearer';
    final etag = request.ifNoneMatch;
    if (etag != null) outgoing.headers['If-None-Match'] = etag;
    final body = request.jsonBody;
    if (body != null) {
      outgoing.headers['Content-Type'] = 'application/json';
      outgoing.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _execute(outgoing).timeout(config.requestTimeout);
    } on TimeoutException {
      throw const RequestTimedOut();
    } on HandshakeException {
      throw const SecureConnectionFailed();
    } on TlsException {
      throw const SecureConnectionFailed();
    } on SocketException {
      throw const NoConnection();
    } on http.ClientException catch (error) {
      throw _classifyClientException(error);
    } on Failure {
      rethrow;
    } on Object {
      throw const Unexpected();
    }

    return _interpret(response);
  }

  Future<http.Response> _execute(http.Request outgoing) async {
    final streamed = await client.send(outgoing);
    return http.Response.fromStream(streamed);
  }

  Failure _classifyClientException(http.ClientException error) {
    final text = error.message.toLowerCase();
    if (text.contains('handshake') || text.contains('certificate')) {
      return const SecureConnectionFailed();
    }
    return const NoConnection();
  }

  ApiResponse _interpret(http.Response response) {
    final status = response.statusCode;
    if ((status >= 200 && status < 300) || status == 304) {
      final type = response.headers['content-type'] ?? '';
      if (status != 304 && type.toLowerCase().contains('text/html')) {
        throw const NoConnection();
      }
      return ApiResponse(
        statusCode: status,
        headers: response.headers,
        body: response.body,
      );
    }
    throw _failureFor(response);
  }

  Failure _failureFor(http.Response response) {
    final code = _errorCode(response.body);
    final message = _errorMessage(response.body);
    switch (response.statusCode) {
      case 400:
        return BadRequest(message);
      case 401:
        return switch (code) {
          'invalid_credentials' => const InvalidCredentials(),
          'invalid_refresh_token' ||
          'refresh_token_reused' => const SessionEnded(),
          _ => const AccessTokenRejected(),
        };
      case 403:
        return const AccountForbidden();
      case 404:
        return const NotFound();
      case 429:
        return RateLimited(_retryAfter(response));
      case 503:
        return const ServiceUnavailable();
    }
    if (response.statusCode >= 500) return const ServiceUnavailable();
    return const Unexpected();
  }

  Duration _retryAfter(http.Response response) {
    final seconds = int.tryParse(response.headers['retry-after'] ?? '');
    return Duration(seconds: (seconds == null || seconds < 1) ? 5 : seconds);
  }

  String? _errorCode(String body) => _errorField(body, 'code');

  String? _errorMessage(String body) => _errorField(body, 'message');

  String? _errorField(String body, String field) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          final value = error[field];
          if (value is String) return value;
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
