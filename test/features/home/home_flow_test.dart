import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/fake_api.dart';
import '../../support/launch.dart';

void main() {
  testWidgets(
    'Home shows the score, the period and every area with a status word',
    (tester) async {
      await launchApp(tester, FakeApi().handler);
      expect(find.text('Hello, Ronald'), findsOneWidget);
      expect(find.text('Your numbers for 1 Nov – 30 Nov 2026'), findsOneWidget);
      expect(find.text('82'), findsOneWidget);
      expect(find.textContaining('Target 80 points'), findsOneWidget);
      expect(find.textContaining('2 points above'), findsOneWidget);
      expect(find.text('Deliveries'), findsWidgets);
      expect(find.text('Safety'), findsWidgets);
      expect(find.text('Needs work'), findsWidgets);
      expect(find.text('No target'), findsWidgets);
      expect(find.textContaining('Updated today'), findsOneWidget);
    },
  );

  testWidgets(
    'offline with saved numbers keeps the numbers and says so calmly',
    (tester) async {
      await launchApp(
        tester,
        (_) async => throw const SocketException('down'),
        withCache: true,
      );
      expect(find.text('82'), findsOneWidget);
      expect(find.text("You're offline"), findsOneWidget);
      expect(
        find.textContaining('Showing your data from today'),
        findsOneWidget,
      );
      expect(find.textContaining('Socket'), findsNothing);
    },
  );

  testWidgets('no saved numbers and no signal shows the full-screen message', (
    tester,
  ) async {
    final api = FakeApi()..failAll = const SocketException('down');
    await launchApp(tester, api.handler);
    expect(find.text("Can't load your numbers"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    api.failAll = null;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('82'), findsOneWidget);
    expect(find.text("Can't load your numbers"), findsNothing);
  });

  testWidgets(
    'a failed refresh with saved numbers uses a snackbar, not a screen',
    (tester) async {
      final api = FakeApi();
      await launchApp(tester, (request) async {
        if (request.url.path.endsWith('/me/performance')) {
          return http.Response(
            '{"error":{"code":"unavailable","message":"Safe to show."}}',
            503,
          );
        }
        return api.handler(request);
      }, withCache: true);
      await settle(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('82'), findsOneWidget);
      expect(
        find.text("Couldn't update. Showing your saved numbers."),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    },
  );

  testWidgets(
    'an ended session keeps the numbers and offers a friendly sign-in',
    (tester) async {
      await launchApp(tester, FakeApi().handler, ended: true, withCache: true);
      expect(find.text('82'), findsOneWidget);
      expect(find.textContaining('Last updated'), findsOneWidget);
      expect(find.text('Update my data'), findsOneWidget);
      expect(find.textContaining('session'), findsNothing);
      expect(find.textContaining('expired'), findsNothing);

      await tester.tap(find.text('Update my data'));
      await settle(tester);
      expect(find.text('Welcome back, Ronald'), findsOneWidget);
      expect(find.text('ronald.k'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'secret');
      await tester.tap(
        find.widgetWithText(FilledButton, 'Update my data').last,
      );
      await settle(tester);
      expect(find.text('Welcome back, Ronald'), findsNothing);
      expect(find.textContaining('Updated today'), findsOneWidget);
    },
  );

  testWidgets('Not now closes the sheet and leaves the numbers', (
    tester,
  ) async {
    await launchApp(tester, FakeApi().handler, ended: true, withCache: true);
    await tester.tap(find.text('Update my data'));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(find.text('Welcome back, Ronald'), findsNothing);
    expect(find.text('82'), findsOneWidget);
  });

  testWidgets(
    'an area shows each measure, a missing value and the API notice',
    (tester) async {
      await launchApp(tester, FakeApi().handler);
      await tester.tap(find.text('Safety').first);
      await settle(tester);
      expect(find.text('Speeding events'), findsOneWidget);
      expect(find.text('Incidents'), findsOneWidget);
      expect(find.text('No data yet'), findsOneWidget);
      expect(
        find.text('No incidents were reported in this period.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Lower is better · Target 2 or fewer'),
        findsOneWidget,
      );
      expect(find.textContaining('needs your attention'), findsOneWidget);
      expect(find.text('See safety records'), findsOneWidget);
    },
  );

  testWidgets('money without a target still shows the amount and the notice', (
    tester,
  ) async {
    await launchApp(tester, FakeApi().handler);
    await tester.scrollUntilVisible(
      find.text('Allowance'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Allowance'));
    await settle(tester);
    expect(find.text('640,000'), findsOneWidget);
    expect(find.text('UGX'), findsOneWidget);
    expect(find.text('No target has been set for this yet.'), findsOneWidget);
  });

  testWidgets(
    'Records lists newest first for the chosen area with the period dates',
    (tester) async {
      final api = FakeApi();
      await launchApp(tester, api.handler);
      await tester.tap(find.text('Records').last);
      await settle(tester);
      expect(find.text('Facility 10'), findsOneWidget);
      expect(find.text('On time'), findsWidgets);
      expect(find.text('Late'), findsWidgets);
      expect(find.text('1 Nov – 30 Nov 2026'), findsOneWidget);
      final records = api.requests.where((u) => u.path.endsWith('/records'));
      expect(records.first.queryParameters['from'], '2026-11-01');
      expect(records.first.queryParameters['to'], '2026-11-30');
    },
  );

  testWidgets('an empty range explains itself and offers to change dates', (
    tester,
  ) async {
    final api = FakeApi(recordsBody: (_) => deliveriesBody(count: 0, total: 0));
    await launchApp(tester, api.handler);
    await tester.tap(find.text('Records').last);
    await settle(tester);
    expect(find.text('No records in these dates'), findsOneWidget);
    expect(find.text('Change dates'), findsOneWidget);
  });

  testWidgets('seeing an area records button opens that area in Records', (
    tester,
  ) async {
    final api = FakeApi(
      recordsBody: (url) => deliveriesBody(count: 1, total: 1),
    );
    await launchApp(tester, api.handler);
    await tester.tap(find.text('Deliveries').first);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('See deliveries records'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('See deliveries records'));
    await settle(tester);
    expect(find.text('Newest first'), findsOneWidget);
  });

  testWidgets(
    'the phone back button goes Home from another tab before leaving',
    (tester) async {
      await launchApp(tester, FakeApi().handler);
      await tester.tap(find.text('Records').last);
      await settle(tester);
      expect(find.text('Newest first'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('Hello, Ronald'), findsOneWidget);
    },
  );

  testWidgets('a driver is told quietly in the last day to sign in again', (
    tester,
  ) async {
    await launchApp(
      tester,
      FakeApi().handler,
      sessionLeft: const Duration(hours: 5),
    );
    expect(
      find.text('Sign in again soon to keep your data fresh'),
      findsOneWidget,
    );
    await tester.tap(find.text('Later'));
    await settle(tester);
    expect(
      find.text('Sign in again soon to keep your data fresh'),
      findsNothing,
    );
  });

  testWidgets('no sign-in reminder while there is plenty of time left', (
    tester,
  ) async {
    await launchApp(tester, FakeApi().handler);
    expect(
      find.text('Sign in again soon to keep your data fresh'),
      findsNothing,
    );
  });

  testWidgets('signing in from the reminder removes it', (tester) async {
    await launchApp(
      tester,
      FakeApi().handler,
      sessionLeft: const Duration(hours: 5),
    );
    await tester.tap(find.text('Sign in now'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.widgetWithText(FilledButton, 'Update my data').last);
    await settle(tester);
    expect(
      find.text('Sign in again soon to keep your data fresh'),
      findsNothing,
    );
  });
}
