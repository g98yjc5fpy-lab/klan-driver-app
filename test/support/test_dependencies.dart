import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/app/dependencies.dart';
import 'package:klan_driver/core/network/api_config.dart';

import 'memory_cache_store.dart';
import 'memory_session_store.dart';
import 'recording_privacy.dart';

http.Response tokenResponse({
  String access = 'access-1',
  String refresh = 'refresh-1',
}) => http.Response(
  jsonEncode({
    'access_token': access,
    'token_type': 'Bearer',
    'expires_in': 900,
    'refresh_token': refresh,
    'refresh_expires_in': 28800,
  }),
  200,
);

http.Response errorResponse(int status, String code) => http.Response(
  '{"error":{"code":"$code","message":"Safe to show."}}',
  status,
);

class TestApp {
  TestApp._(this.dependencies, this.cache, this.sessionStore, this.privacy);

  final AppDependencies dependencies;
  final MemoryCacheStore cache;
  final MemorySessionStore sessionStore;
  final RecordingPrivacy privacy;

  static Future<TestApp> create(
    MockClientHandler handler, {
    void Function(MemoryCacheStore cache, MemorySessionStore session)? seed,
  }) async {
    final cache = MemoryCacheStore();
    final sessionStore = MemorySessionStore();
    seed?.call(cache, sessionStore);
    final privacy = RecordingPrivacy();
    final dependencies = await AppDependencies.create(
      cache: cache,
      sessionStore: sessionStore,
      client: MockClient(handler),
      config: ApiConfig.production,
      sleeper: (_) async {},
      privacy: privacy,
    );
    return TestApp._(dependencies, cache, sessionStore, privacy);
  }
}
