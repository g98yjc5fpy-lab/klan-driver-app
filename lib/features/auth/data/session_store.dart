import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/session_tokens.dart';

abstract interface class SessionStore {
  Future<SessionTokens?> readTokens();

  Future<void> writeTokens(SessionTokens tokens);

  Future<void> clearTokens();

  Future<SessionTokens?> readPendingLogout();

  Future<void> writePendingLogout(SessionTokens tokens);

  Future<void> clearPendingLogout();

  Future<String?> readUsername();

  Future<void> writeUsername(String username);

  Future<void> clearAll();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: true),
          );

  static const _live = '';
  static const _pending = 'pending_';
  static const _access = 'access_token';
  static const _refresh = 'refresh_token';
  static const _accessExpiry = 'access_expires_at';
  static const _sessionEnd = 'session_ends_at';
  static const _username = 'username';

  final FlutterSecureStorage _storage;

  @override
  Future<SessionTokens?> readTokens() => _read(_live);

  @override
  Future<void> writeTokens(SessionTokens tokens) => _write(_live, tokens);

  @override
  Future<void> clearTokens() => _delete(_live);

  @override
  Future<SessionTokens?> readPendingLogout() => _read(_pending);

  @override
  Future<void> writePendingLogout(SessionTokens tokens) =>
      _write(_pending, tokens);

  @override
  Future<void> clearPendingLogout() => _delete(_pending);

  Future<SessionTokens?> _read(String slot) async {
    final access = await _storage.read(key: '$slot$_access');
    final refresh = await _storage.read(key: '$slot$_refresh');
    final accessExpiry = await _storage.read(key: '$slot$_accessExpiry');
    final sessionEnd = await _storage.read(key: '$slot$_sessionEnd');
    if (access == null ||
        refresh == null ||
        accessExpiry == null ||
        sessionEnd == null) {
      return null;
    }
    final accessAt = DateTime.tryParse(accessExpiry);
    final endAt = DateTime.tryParse(sessionEnd);
    if (accessAt == null || endAt == null) return null;
    return SessionTokens(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: accessAt,
      sessionEndsAt: endAt,
    );
  }

  Future<void> _write(String slot, SessionTokens tokens) async {
    await _storage.write(key: '$slot$_refresh', value: tokens.refreshToken);
    await _storage.write(key: '$slot$_access', value: tokens.accessToken);
    await _storage.write(
      key: '$slot$_accessExpiry',
      value: tokens.accessExpiresAt.toUtc().toIso8601String(),
    );
    await _storage.write(
      key: '$slot$_sessionEnd',
      value: tokens.sessionEndsAt.toUtc().toIso8601String(),
    );
  }

  Future<void> _delete(String slot) async {
    await _storage.delete(key: '$slot$_access');
    await _storage.delete(key: '$slot$_refresh');
    await _storage.delete(key: '$slot$_accessExpiry');
    await _storage.delete(key: '$slot$_sessionEnd');
  }

  @override
  Future<String?> readUsername() => _storage.read(key: _username);

  @override
  Future<void> writeUsername(String username) =>
      _storage.write(key: _username, value: username);

  @override
  Future<void> clearAll() async {
    await _delete(_live);
    await _delete(_pending);
    await _storage.delete(key: _username);
  }
}
