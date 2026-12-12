import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klan_driver/features/performance/domain/area.dart';
import 'package:klan_driver/features/performance/presentation/performance_providers.dart';
import 'package:klan_driver/features/records/presentation/records_providers.dart';

import '../support/fake_api.dart';
import '../support/fonts.dart';
import '../support/launch.dart';
import '../support/live_payload.dart';

String _driving(
  int count, {
  int total = 25,
  String prefix = 'r',
  int page = 1,
}) => jsonEncode({
  'data': [
    for (var i = 0; i < count; i++)
      {
        'id': '$prefix$i',
        'day': '2025-05-01',
        'km': 100,
        'hours': 8,
        'trips': 2,
        'clocked_in': true,
      },
  ],
  'meta': {'page': page, 'pageSize': 10, 'total': total},
});

void main() {
  setUpAll(loadAppFonts);

  group('records paging misbehaves', () {
    Future<ProviderContainer> open(
      WidgetTester tester,
      MockClientHandler handler,
    ) async {
      final app = await launchApp(tester, handler);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      expect(app.dependencies, isNotNull);
      return container;
    }

    testWidgets('an empty page that promises more stops the loading', (
      tester,
    ) async {
      var calls = 0;
      final api = FakeApi()..performance = liveShapedBody();
      final container = await open(tester, (request) async {
        if (request.url.path.endsWith('/records')) {
          final page = int.parse(request.url.queryParameters['page']!);
          if (page > 1) calls++;
          return http.Response(
            page == 1 ? _driving(10) : _driving(0, page: page),
            200,
          );
        }
        return api.handler(request);
      });
      const filter = RecordsFilter(area: Area.driving);
      final notifier = container.read(recordsProvider(filter).notifier);
      container.read(recordsProvider(filter));
      await tester.pump(const Duration(milliseconds: 200));
      await notifier.loadMore();
      await notifier.loadMore();
      await notifier.loadMore();
      expect(container.read(recordsProvider(filter)).hasMore, isFalse);
      expect(calls, lessThanOrEqualTo(2));
    });

    testWidgets('records repeated on the next page are shown once', (
      tester,
    ) async {
      final api = FakeApi()..performance = liveShapedBody();
      final container = await open(tester, (request) async {
        if (request.url.path.endsWith('/records')) {
          return http.Response(_driving(10), 200);
        }
        return api.handler(request);
      });
      const filter = RecordsFilter(area: Area.driving);
      final notifier = container.read(recordsProvider(filter).notifier);
      container.read(recordsProvider(filter));
      await tester.pump(const Duration(milliseconds: 200));
      await notifier.loadMore();
      final ids = container
          .read(recordsProvider(filter))
          .items
          .map((r) => r.id);
      expect(ids.toSet().length, ids.length);
    });
  });

  group('hammering buttons', () {
    testWidgets('ten refresh taps make one request, not ten', (tester) async {
      final api = FakeApi()..performance = liveShapedBody();
      final gate = Completer<void>();
      await launchApp(tester, (request) async {
        if (request.url.path.endsWith('/me/performance')) {
          await gate.future;
        }
        return api.handler(request);
      });
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      final notifier = container.read(performanceProvider.notifier);
      final taps = [for (var i = 0; i < 10; i++) notifier.refresh()];
      gate.complete();
      await Future.wait(taps);
      await settle(tester);
      expect(api.performanceCalls, 1);
    });

    testWidgets('a double tap on sign in sends one login', (tester) async {
      var logins = 0;
      final api = FakeApi()..performance = liveShapedBody();
      await launchApp(tester, (request) async {
        if (request.url.path.endsWith('/auth/login')) {
          logins++;
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
        return api.handler(request);
      }, signedIn: false);
      await tester.enterText(find.byType(TextField).first, 'ronald.k');
      await tester.enterText(find.byType(TextField).last, 'pässwörd 123');
      await tester.pump();
      final button = find.widgetWithText(FilledButton, 'Sign in');
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.widgetWithText(FilledButton, 'Signing in…'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(logins, 1);
    });
  });

  group('the screen is not what we designed for', () {
    Future<void> visitEverything(WidgetTester tester, Size size) async {
      await launchApp(
        tester,
        (FakeApi()..performance = liveShapedBody()).handler,
        size: size,
      );
      expect(tester.takeException(), isNull, reason: 'home');
      await tester.tap(find.text('Records').last);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'records');
      await tester.tap(find.text('Settings').last);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'settings');
      await tester.tap(find.text('Home').last);
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('Deliveries'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Deliveries').first);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'area');
    }

    testWidgets('a phone turned sideways', (tester) async {
      await visitEverything(tester, const Size(1280, 720));
    });

    testWidgets('the smallest phones still on the road', (tester) async {
      await visitEverything(tester, const Size(640, 960));
    });

    testWidgets('a tablet', (tester) async {
      await visitEverything(tester, const Size(1600, 2560));
    });
  });

  group('the data is odd', () {
    testWidgets('a performance reply with no areas says so', (tester) async {
      final body = jsonDecode(liveShapedBody()) as Map<String, dynamic>;
      (body['data'] as Map<String, dynamic>)['areas'] = <Object?>[];
      await launchApp(
        tester,
        (FakeApi()..performance = jsonEncode(body)).handler,
        size: const Size(720, 1520),
      );
      expect(
        find.text('No areas to show yet. Pull down to refresh.'),
        findsOne,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a very long name and facility never overflow', (tester) async {
      final longName = 'Nakawunguwanyiwanyi' * 6;
      final api = FakeApi(
        recordsBody: (_) => jsonEncode({
          'data': [
            {
              'id': 'd1',
              'trip_id': 't1',
              'facility': longName,
              'client': longName,
              'last_mile': true,
              'delivered_at': '2026-11-29T11:20:00Z',
              'due_day': null,
              'timing': 'on_time',
              'pod_available': true,
              'score': 96,
            },
          ],
          'meta': {'page': 1, 'pageSize': 10, 'total': 1},
        }),
      )..performance = liveShapedBody();
      await launchApp(tester, api.handler, size: const Size(640, 1136));
      await tester.tap(find.text('Records').last);
      await settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nonsense saved settings fall back to defaults', (
      tester,
    ) async {
      await launchApp(
        tester,
        (FakeApi()..performance = liveShapedBody()).handler,
        settings: {
          'display.theme': 'neon',
          'display.textSize': 'gigantic',
          'display.highContrast': 'maybe',
        },
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Hello, Ronald'), findsOneWidget);
    });
  });

  group('signing out mid-flight', () {
    testWidgets('a late answer after sign out does not crash or resurrect', (
      tester,
    ) async {
      final gate = Completer<void>();
      final api = FakeApi()..performance = liveShapedBody();
      final app = await launchApp(tester, (request) async {
        if (request.url.path.endsWith('/me/performance')) {
          await gate.future;
        }
        return api.handler(request);
      });
      await tester.runAsync(() => app.dependencies.auth.signOut());
      await settle(tester);
      gate.complete();
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Hello, Ronald'), findsNothing);
    });
  });
}
