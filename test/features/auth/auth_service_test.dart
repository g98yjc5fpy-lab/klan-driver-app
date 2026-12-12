import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/storage/cache_store.dart';

import '../../support/test_dependencies.dart';

void main() {
  CacheEntry entry() => CacheEntry(
    key: 'performance',
    body: '{}',
    fetchedAt: DateTime.utc(2026, 12, 10),
  );

  test('the same driver signing in again keeps the saved numbers', () async {
    final app = await TestApp.create((_) async => tokenResponse());
    await app.dependencies.auth.signIn('Ronald.K', 'secret');
    await app.cache.write(entry());
    await app.dependencies.auth.signIn('ronald.k ', 'secret');
    expect(app.cache.entries, isNotEmpty);
  });

  test('a different driver never sees the previous driver numbers', () async {
    final app = await TestApp.create((_) async => tokenResponse());
    await app.dependencies.auth.signIn('ronald.k', 'secret');
    await app.cache.write(entry());
    await app.dependencies.auth.signIn('someone.else', 'secret');
    expect(app.cache.entries, isEmpty);
  });

  test(
    'leftover numbers with no remembered driver are wiped at sign-in',
    () async {
      final app = await TestApp.create((_) async => tokenResponse());
      await app.cache.write(entry());
      await app.dependencies.auth.signIn('ronald.k', 'secret');
      expect(app.cache.entries, isEmpty);
    },
  );

  test(
    'signing out wipes numbers, tokens and username but not settings',
    () async {
      final app = await TestApp.create((_) async => tokenResponse());
      await app.dependencies.auth.signIn('ronald.k', 'secret');
      await app.cache.write(entry());
      await app.cache.writeSetting('display.theme', 'dark');
      await app.dependencies.auth.signOut();
      expect(app.cache.entries, isEmpty);
      expect(app.sessionStore.tokens, isNull);
      expect(app.sessionStore.username, isNull);
      expect(app.cache.settings['display.theme'], 'dark');
    },
  );
}
