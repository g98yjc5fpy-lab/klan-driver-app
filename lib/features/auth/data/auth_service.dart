import '../../../core/storage/cache_store.dart';
import 'session_manager.dart';

class AuthService {
  AuthService({required SessionManager session, required CacheStore cache})
    : _session = session,
      _cache = cache;

  final SessionManager _session;
  final CacheStore _cache;

  SessionManager get session => _session;

  Future<String?> savedUsername() => _session.savedUsername();

  Future<void> signIn(String username, String password) async {
    final cleaned = username.trim();
    final previous = await _session.savedUsername();
    final sameDriver =
        previous != null && previous.toLowerCase() == cleaned.toLowerCase();
    await _session.signIn(
      cleaned,
      password,
      beforeStart: sameDriver ? null : _cache.clearEntries,
    );
  }

  Future<void> signOut() async {
    try {
      await _cache.clearEntries();
    } on Object {
      await _clearEverything();
    }
    await _session.signOut();
  }

  Future<void> _clearEverything() async {
    try {
      await _cache.clearAll();
    } on Object {
      return;
    }
  }
}
