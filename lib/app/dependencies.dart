import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/http_transport.dart';
import '../core/platform/screen_privacy.dart';
import '../core/storage/cache_store.dart';
import '../core/storage/cached_fetcher.dart';
import '../core/storage/memory_cache_store.dart';
import '../core/storage/resilient_cache_store.dart';
import '../core/storage/sqlite_cache_store.dart';
import '../features/auth/data/auth_service.dart';
import '../features/auth/data/session_manager.dart';
import '../features/auth/data/session_store.dart';
import '../features/performance/data/performance_repository.dart';
import '../features/records/data/records_repository.dart';
import '../features/settings/data/display_settings_store.dart';
import 'theme/display_settings.dart';

class AppDependencies {
  AppDependencies({
    required this.cache,
    required this.auth,
    required this.performance,
    required this.records,
    required this.settingsStore,
    required this.initialSettings,
    required this.guideSeen,
    required this.privacy,
  });

  final CacheStore cache;
  final AuthService auth;
  final PerformanceRepository performance;
  final RecordsRepository records;
  final DisplaySettingsStore settingsStore;
  final DisplaySettings initialSettings;
  final bool guideSeen;
  final ScreenPrivacy privacy;

  SessionManager get session => auth.session;

  static Future<AppDependencies> create({
    required CacheStore cache,
    required SessionStore sessionStore,
    required http.Client client,
    ApiConfig? config,
    Sleeper? sleeper,
    ScreenPrivacy privacy = const AndroidScreenPrivacy(),
  }) async {
    final safeCache = ResilientCacheStore(cache);
    final transport = HttpTransport(
      client: client,
      config: config ?? ApiConfig.production,
      sleeper: sleeper,
    );
    final session = SessionManager(transport: transport, store: sessionStore);
    await session.restore();
    final api = ApiClient(transport: transport, session: session);
    final fetcher = CachedFetcher(api: api, cache: safeCache);
    final settingsStore = DisplaySettingsStore(safeCache);
    final initialSettings = await settingsStore.load();
    await privacy.protect(initialSettings.protectScreen);
    return AppDependencies(
      cache: safeCache,
      auth: AuthService(session: session, cache: safeCache),
      performance: PerformanceRepository(fetcher),
      records: RecordsRepository(fetcher),
      settingsStore: settingsStore,
      initialSettings: initialSettings,
      guideSeen: await settingsStore.guideSeen(),
      privacy: privacy,
    );
  }

  static Future<AppDependencies> production() async => create(
    cache: await _openCache(),
    sessionStore: SecureSessionStore(),
    client: http.Client(),
  );

  static Future<CacheStore> _openCache() async {
    final first = await _tryOpen();
    if (first != null) return first;
    await SqliteCacheStore.discard();
    return await _tryOpen() ?? InMemoryCacheStore();
  }

  static Future<CacheStore?> _tryOpen() async {
    try {
      return await SqliteCacheStore.open();
    } on Object {
      return null;
    }
  }
}

final dependenciesProvider = Provider<AppDependencies>(
  (ref) => throw StateError('dependenciesProvider must be overridden'),
);

final sessionStatusProvider =
    NotifierProvider<SessionStatusNotifier, SessionStatus>(
      SessionStatusNotifier.new,
    );

class SessionStatusNotifier extends Notifier<SessionStatus> {
  late final SessionManager _session;

  @override
  SessionStatus build() {
    _session = ref.watch(dependenciesProvider).session;
    void listener() => state = _session.status.value;
    _session.status.addListener(listener);
    ref.onDispose(() => _session.status.removeListener(listener));
    return _session.status.value;
  }
}

final displaySettingsProvider =
    NotifierProvider<DisplaySettingsNotifier, DisplaySettings>(
      DisplaySettingsNotifier.new,
    );

class DisplaySettingsNotifier extends Notifier<DisplaySettings> {
  @override
  DisplaySettings build() => ref.watch(dependenciesProvider).initialSettings;

  Future<void> update(DisplaySettings next) async {
    final changedPrivacy = next.protectScreen != state.protectScreen;
    state = next;
    if (changedPrivacy) {
      await ref.read(dependenciesProvider).privacy.protect(next.protectScreen);
    }
    await ref.read(dependenciesProvider).settingsStore.save(next);
  }
}
