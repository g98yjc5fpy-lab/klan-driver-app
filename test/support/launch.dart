import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:klan_driver/app/app.dart';
import 'package:klan_driver/app/dependencies.dart';
import 'package:klan_driver/core/state/resource_notifier.dart';
import 'package:klan_driver/core/storage/cache_store.dart';
import 'package:klan_driver/features/auth/domain/session_tokens.dart';

import 'fake_api.dart';
import 'memory_cache_store.dart';
import 'memory_session_store.dart';
import 'test_dependencies.dart';

Future<TestApp> launchApp(
  WidgetTester tester,
  MockClientHandler handler, {
  bool signedIn = true,
  bool ended = false,
  bool withCache = false,
  bool guideSeen = true,
  Size size = const Size(720, 2800),
  Map<String, String> settings = const {},
  String? performance,
  Duration sessionLeft = const Duration(days: 4),
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final app = await tester.runAsync(
    () => TestApp.create(
      handler,
      seed: (MemoryCacheStore cache, MemorySessionStore session) {
        if (signedIn) {
          session.username = 'ronald.k';
          if (!ended) {
            session.tokens = SessionTokens(
              accessToken: 'access-1',
              refreshToken: 'refresh-1',
              accessExpiresAt: DateTime.now().add(const Duration(hours: 1)),
              sessionEndsAt: DateTime.now().add(sessionLeft),
            );
          }
        }
        if (guideSeen) cache.settings['guide.seen'] = 'true';
        cache.settings.addAll(settings);
        if (withCache) {
          cache.entries['performance'] = CacheEntry(
            key: 'performance',
            body: performance ?? performanceBody(),
            fetchedAt: DateTime.now().subtract(const Duration(hours: 3)),
          );
          cache.entries['me'] = CacheEntry(
            key: 'me',
            body: driverBody(),
            fetchedAt: DateTime.now().subtract(const Duration(hours: 3)),
          );
        }
      },
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dependenciesProvider.overrideWithValue(app!.dependencies),
        retryDelayProvider.overrideWithValue((_) => null),
      ],
      child: const KlanDriverApp(),
    ),
  );
  await settle(tester);
  return app;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
