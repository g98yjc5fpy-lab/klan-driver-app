import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/fake_api.dart';
import '../../support/launch.dart';

Future<void> _signInThroughTheScreen(WidgetTester tester) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'ronald.k');
  await tester.enterText(fields.at(1), 'secret');
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await settle(tester);
}

Future<void> _signOutThroughSettings(WidgetTester tester) async {
  await tester.tap(find.text('Settings').last);
  await settle(tester);
  await tester.scrollUntilVisible(
    find.widgetWithText(FilledButton, 'Sign out'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
  await settle(tester);
  await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
  await settle(tester);
}

void main() {
  testWidgets('signing in again after signing out shows the numbers, not an '
      'error', (tester) async {
    final api = FakeApi();
    final app = await launchApp(tester, (request) async {
      if (request.url.path.endsWith('/auth/logout')) {
        return http.Response('', 204);
      }
      return api.handler(request);
    }, withCache: true);
    expect(find.textContaining('Hello, Ronald'), findsOneWidget);

    await _signOutThroughSettings(tester);
    expect(find.text('Sign in'), findsWidgets);

    await _signInThroughTheScreen(tester);
    expect(find.textContaining('Sign in to update'), findsNothing);
    expect(find.textContaining('Hello, Ronald'), findsOneWidget);
    expect(app.sessionStore.tokens, isNotNull);
  });

  testWidgets(
    'the same holds when the first sign out cannot reach the server',
    (tester) async {
      final api = FakeApi();
      await launchApp(tester, (request) async {
        if (request.url.path.endsWith('/auth/logout')) {
          throw http.ClientException('no signal');
        }
        return api.handler(request);
      }, withCache: true);
      await _signOutThroughSettings(tester);
      await _signInThroughTheScreen(tester);
      expect(find.textContaining('Sign in to update'), findsNothing);
      expect(find.textContaining('Hello, Ronald'), findsOneWidget);
    },
  );
}
