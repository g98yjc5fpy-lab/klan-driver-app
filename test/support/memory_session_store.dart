import 'package:klan_driver/features/auth/data/session_store.dart';
import 'package:klan_driver/features/auth/domain/session_tokens.dart';

class MemorySessionStore implements SessionStore {
  SessionTokens? tokens;
  SessionTokens? pendingLogout;
  String? username;

  @override
  Future<SessionTokens?> readTokens() async => tokens;

  @override
  Future<void> writeTokens(SessionTokens value) async => tokens = value;

  @override
  Future<void> clearTokens() async => tokens = null;

  @override
  Future<SessionTokens?> readPendingLogout() async => pendingLogout;

  @override
  Future<void> writePendingLogout(SessionTokens value) async =>
      pendingLogout = value;

  @override
  Future<void> clearPendingLogout() async => pendingLogout = null;

  @override
  Future<String?> readUsername() async => username;

  @override
  Future<void> writeUsername(String value) async => username = value;

  @override
  Future<void> clearAll() async {
    tokens = null;
    pendingLogout = null;
    username = null;
  }
}
