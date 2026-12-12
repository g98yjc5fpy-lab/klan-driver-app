import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/http_transport.dart';
import '../../../core/network/retry_policy.dart';
import '../domain/session_tokens.dart';
import 'session_store.dart';

enum SessionStatus { signedOut, active, ended }

class SessionManager {
  SessionManager({
    required HttpTransport transport,
    required SessionStore store,
    DateTime Function()? now,
    this.refreshMargin = const Duration(seconds: 30),
    this.logoutPatience = const Duration(seconds: 4),
  }) : _transport = transport,
       _store = store,
       _now = now ?? DateTime.now;

  final HttpTransport _transport;
  final SessionStore _store;
  final DateTime Function() _now;
  final Duration refreshMargin;
  final Duration logoutPatience;

  final ValueNotifier<SessionStatus> status = ValueNotifier<SessionStatus>(
    SessionStatus.signedOut,
  );

  Future<SessionTokens>? _refreshInFlight;
  Future<void>? _leftoverInFlight;
  SessionTokens? _live;
  bool _leftOnPurpose = false;
  int _generation = 0;

  Future<void> restore() async {
    _leftOnPurpose = false;
    try {
      await _readSavedSession();
    } on Object {
      status.value = SessionStatus.signedOut;
    }
    unawaited(endLeftoverSession());
  }

  Future<void> _readSavedSession() async {
    final tokens = await _store.readTokens();
    final username = await _store.readUsername();
    _live = tokens;
    if (tokens == null) {
      status.value = username == null
          ? SessionStatus.signedOut
          : SessionStatus.ended;
      return;
    }
    status.value = SessionStatus.active;
  }

  Future<SessionTokens?> _readLive() async {
    final held = _live;
    if (held != null) return held;
    final saved = await _store.readTokens();
    _live = saved;
    return saved;
  }

  Future<void> _saveLive(SessionTokens tokens) async {
    _live = tokens;
    try {
      await _store.writeTokens(tokens);
    } on Object {
      return;
    }
  }

  Future<void> _forgetLive() async {
    _live = null;
    try {
      await _store.clearTokens();
    } on Object {
      return;
    }
  }

  Future<String?> savedUsername() => _store.readUsername();

  Future<DateTime?> sessionEndsAt() async => (await _readLive())?.sessionEndsAt;

  Future<void> signIn(
    String username,
    String password, {
    Future<void> Function()? beforeStart,
  }) async {
    await _closeLeftoverFirst();
    final ApiResponse response;
    try {
      response = await _transport.send(
        ApiRequest(
          method: 'POST',
          path: '/auth/login',
          jsonBody: {'username': username, 'password': password},
        ),
        retry: RetryPolicy.serverRespondedOnly,
      );
    } on AccessTokenRejected {
      throw const InvalidCredentials();
    } on SessionEnded {
      throw const InvalidCredentials();
    }
    final tokens = SessionTokens.fromResponse(response, _now());
    await _runBeforeStart(beforeStart);
    _generation++;
    await _saveLive(tokens);
    await _saveUsername(username);
    _leftOnPurpose = false;
    status.value = SessionStatus.active;
  }

  Future<void> _runBeforeStart(Future<void> Function()? beforeStart) async {
    if (beforeStart == null) return;
    try {
      await beforeStart();
    } on Object {
      return;
    }
  }

  Future<void> _saveUsername(String username) async {
    try {
      await _store.writeUsername(username);
    } on Object {
      return;
    }
  }

  Future<void> _closeLeftoverFirst() async {
    try {
      await endLeftoverSession().timeout(logoutPatience);
    } on Object {
      return;
    }
  }

  Future<String> accessToken() async {
    final tokens = await _readLive();
    if (tokens == null) {
      await _markEnded();
      throw const SessionEnded();
    }
    final clockSaysOver = tokens.sessionIsOver(_now());
    if (clockSaysOver || tokens.accessNeedsRefresh(_now(), refreshMargin)) {
      return (await _refresh()).accessToken;
    }
    return tokens.accessToken;
  }

  Future<String> recoverFromRejection(String rejectedToken) async {
    final tokens = await _readLive();
    if (tokens == null) {
      await _markEnded();
      throw const SessionEnded();
    }
    if (tokens.accessToken != rejectedToken) return tokens.accessToken;
    return (await _refresh()).accessToken;
  }

  Future<void> signOut() async {
    _leftOnPurpose = true;
    final closed = await _endOnServer();
    final leftover = closed ? null : await _readTokensQuietly();
    _live = null;
    await _wipeSavedSession();
    _generation++;
    if (leftover != null) await _keepForLater(leftover);
    status.value = SessionStatus.signedOut;
  }

  Future<void> _wipeSavedSession() async {
    try {
      await _store.clearAll();
    } on Object {
      await _forgetLive();
    }
  }

  Future<bool> _endOnServer() async {
    try {
      await _closeOnServer().timeout(logoutPatience);
      return true;
    } on SessionEnded {
      return true;
    } on AccessTokenRejected {
      return true;
    } on Failure {
      return false;
    } on TimeoutException {
      return false;
    }
  }

  Future<void> _closeOnServer() async {
    final token = await accessToken();
    await _transport.send(_logoutRequest(token), retry: RetryPolicy.none);
  }

  ApiRequest _logoutRequest(String accessToken) => ApiRequest(
    method: 'POST',
    path: '/auth/logout',
    bearerToken: accessToken,
  );

  Future<SessionTokens?> _readTokensQuietly() async {
    try {
      return await _readLive();
    } on Object {
      return null;
    }
  }

  Future<void> _keepForLater(SessionTokens tokens) async {
    try {
      await _store.writePendingLogout(tokens);
    } on Object {
      return;
    }
  }

  Future<void> _dropLeftover() async {
    try {
      await _store.clearPendingLogout();
    } on Object {
      return;
    }
  }

  Future<void> endLeftoverSession() {
    final running = _leftoverInFlight;
    if (running != null) return running;
    final started = _closeLeftoverSession().whenComplete(() {
      _leftoverInFlight = null;
    });
    _leftoverInFlight = started;
    return started;
  }

  Future<void> _closeLeftoverSession() async {
    final SessionTokens? leftover;
    try {
      leftover = await _store.readPendingLogout();
    } on Object {
      return;
    }
    if (leftover == null) return;
    if (leftover.sessionIsOver(_now())) {
      await _dropLeftover();
      return;
    }
    try {
      var tokens = leftover;
      if (tokens.accessNeedsRefresh(_now(), refreshMargin)) {
        tokens = await _exchange(tokens.refreshToken);
        await _keepForLater(tokens);
      }
      await _transport
          .send(_logoutRequest(tokens.accessToken), retry: RetryPolicy.none)
          .timeout(logoutPatience);
      await _dropLeftover();
    } on SessionEnded {
      await _dropLeftover();
    } on AccessTokenRejected {
      await _dropLeftover();
    } on Failure {
      return;
    } on TimeoutException {
      return;
    }
  }

  Future<SessionTokens> _refresh() {
    final running = _refreshInFlight;
    if (running != null) return running;
    final started = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    _refreshInFlight = started;
    return started;
  }

  Future<SessionTokens> _performRefresh() async {
    final current = await _readLive();
    if (current == null) {
      await _markEnded();
      throw const SessionEnded();
    }
    final generation = _generation;
    try {
      final next = await _exchange(current.refreshToken);
      if (generation != _generation) throw const SessionEnded();
      await _saveLive(next);
      return next;
    } on SessionEnded {
      if (generation == _generation) await _markEnded();
      rethrow;
    } on AccessTokenRejected {
      if (generation == _generation) await _markEnded();
      throw const SessionEnded();
    }
  }

  Future<SessionTokens> _exchange(String refreshToken) async {
    final response = await _transport.send(
      ApiRequest(
        method: 'POST',
        path: '/auth/refresh',
        jsonBody: {'refresh_token': refreshToken},
      ),
      retry: RetryPolicy.serverRespondedOnly,
    );
    return SessionTokens.fromResponse(response, _now());
  }

  Future<void> _markEnded() async {
    await _forgetLive();
    if (_leftOnPurpose) return;
    status.value = SessionStatus.ended;
  }
}
