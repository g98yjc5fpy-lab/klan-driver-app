import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/app/app.dart';
import 'package:klan_driver/app/dependencies.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/test_dependencies.dart';

Future<TestApp> _launch(WidgetTester tester, MockClientHandler handler) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(720, 1480);
  addTearDown(tester.view.reset);
  final app = await tester.runAsync(() => TestApp.create(handler));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [dependenciesProvider.overrideWithValue(app!.dependencies)],
      child: const KlanDriverApp(),
    ),
  );
  await tester.pump();
  return app;
}

Future<void> _fill(WidgetTester tester, String user, String password) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), user);
  await tester.enterText(fields.at(1), password);
}

Future<void> _tapSignIn(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('a locked login is told its details are not right', (
    tester,
  ) async {
    await _launch(tester, (_) async => errorResponse(401, 'unauthorized'));
    await _fill(tester, 'ronald', 'secret');
    await _tapSignIn(tester);
    expect(find.textContaining("isn't right"), findsOneWidget);
    expect(find.textContaining('saved numbers'), findsNothing);
  });

  testWidgets('a busy service at sign-in is not blamed on the password', (
    tester,
  ) async {
    await _launch(tester, (_) async => errorResponse(503, 'unavailable'));
    await _fill(tester, 'ronald', 'secret');
    await _tapSignIn(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(find.textContaining("Can't sign in right now"), findsOneWidget);
    expect(find.textContaining("isn't right"), findsNothing);
  });

  testWidgets('too many tries at sign-in says how long to wait', (
    tester,
  ) async {
    await _launch(
      tester,
      (_) async => http.Response(
        '{"error":{"code":"rate_limited","message":"Safe to show."}}',
        429,
        headers: {'retry-after': '120'},
      ),
    );
    await _fill(tester, 'ronald', 'secret');
    await _tapSignIn(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Too many tries'), findsOneWidget);
    expect(find.textContaining('2 minutes'), findsOneWidget);
  });
  testWidgets('shows the sign-in form on first launch', (tester) async {
    await _launch(tester, (_) async => tokenResponse());
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(
      find.textContaining('You need a signal to sign in and to update'),
      findsOneWidget,
    );
  });

  testWidgets('asks for both fields instead of calling the server', (
    tester,
  ) async {
    var calls = 0;
    await _launch(tester, (_) async {
      calls++;
      return tokenResponse();
    });
    await _fill(tester, 'ronald', '');
    await _tapSignIn(tester);
    expect(find.text('Enter your username and your password.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('a wrong password gives a plain message and keeps the form', (
    tester,
  ) async {
    await _launch(
      tester,
      (_) async => errorResponse(401, 'invalid_credentials'),
    );
    await _fill(tester, 'ronald', 'wrong');
    await _tapSignIn(tester);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text("That didn't work"), findsOneWidget);
    expect(find.textContaining("isn't right"), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
  });

  testWidgets('having no signal says so without technical words', (
    tester,
  ) async {
    await _launch(tester, (_) async => throw const SocketException('down'));
    await _fill(tester, 'ronald', 'secret');
    await _tapSignIn(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('No signal'), findsOneWidget);
    expect(find.text('Connect to the internet to sign in.'), findsOneWidget);
    expect(find.textContaining('SocketException'), findsNothing);
  });

  testWidgets('an account with no data gets its own screen and a way back', (
    tester,
  ) async {
    await _launch(tester, (_) async => errorResponse(403, 'forbidden'));
    await _fill(tester, 'ronald', 'secret');
    await _tapSignIn(tester);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No data for your account yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Back to sign in'));
    await tester.pump();
    expect(find.text('Username'), findsOneWidget);
  });

  testWidgets('a good sign-in leaves the form and never stores the password', (
    tester,
  ) async {
    final app = await _launch(tester, (_) async => tokenResponse());
    expect(app.sessionStore.tokens, isNull);
    await _fill(tester, 'ronald', 'secret');
    await _tapSignIn(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TextField), findsNothing);
    expect(app.sessionStore.username, 'ronald');
    expect(app.sessionStore.tokens, isNotNull);
    expect(app.sessionStore.tokens.toString(), isNot(contains('secret')));
  });
}
