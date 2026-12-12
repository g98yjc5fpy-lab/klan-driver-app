import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/app/theme/display_settings.dart';

import '../../support/fake_api.dart';
import '../../support/launch.dart';

Future<void> reveal(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

void main() {
  testWidgets('a first-time driver gets the four step guide once', (
    tester,
  ) async {
    final app = await launchApp(tester, FakeApi().handler, guideSeen: false);
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text('Your overall score'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Your areas'), findsWidgets);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Step 4 of 4'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.text('Step 4 of 4'), findsNothing);
    expect(await app.dependencies.settingsStore.guideSeen(), isTrue);
  });

  testWidgets('Skip closes the guide and it does not come back', (
    tester,
  ) async {
    final app = await launchApp(tester, FakeApi().handler, guideSeen: false);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(find.textContaining('Step 1'), findsNothing);
    expect(await app.dependencies.settingsStore.guideSeen(), isTrue);
  });

  testWidgets('Settings shows the account first, then looks, data and help', (
    tester,
  ) async {
    await launchApp(tester, FakeApi().handler);
    await tester.tap(find.text('Settings').last);
    await settle(tester);
    expect(find.text('Your account'), findsOneWidget);
    expect(find.text('Ronald Kato'), findsOneWidget);
    expect(find.text('ronald.k'), findsOneWidget);
    expect(find.text('Truck 7'), findsOneWidget);
    expect(find.text('How the app looks'), findsOneWidget);
    expect(find.text('Your data'), findsOneWidget);
    await reveal(tester, find.text('Show me around again'));
    expect(find.text('Show me around again'), findsOneWidget);
    await reveal(tester, find.widgetWithText(FilledButton, 'Sign out'));
    expect(find.widgetWithText(FilledButton, 'Sign out'), findsOneWidget);
  });

  testWidgets('text size and colours change and are remembered', (
    tester,
  ) async {
    final app = await launchApp(tester, FakeApi().handler);
    await tester.tap(find.text('Settings').last);
    await settle(tester);
    await tester.tap(find.text('Extra large'));
    await settle(tester);
    await tester.tap(find.text('Dark'));
    await settle(tester);
    final saved = await app.dependencies.settingsStore.load();
    expect(saved.textSize, TextSize.extraLarge);
    expect(saved.theme, ThemeChoice.dark);
    expect(saved.highContrast, isFalse);
  });

  testWidgets('signing out asks first and Stay signed in changes nothing', (
    tester,
  ) async {
    await launchApp(tester, FakeApi().handler);
    await tester.tap(find.text('Settings').last);
    await settle(tester);
    await reveal(tester, find.widgetWithText(FilledButton, 'Sign out'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await settle(tester);
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Stay signed in'));
    await settle(tester);
    expect(find.text('Sign out?'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Sign out'), findsOneWidget);
  });

  testWidgets(
    'confirming sign out returns to the sign in screen and clears numbers',
    (tester) async {
      final app = await launchApp(tester, FakeApi().handler, withCache: true);
      await tester.tap(find.text('Settings').last);
      await settle(tester);
      await reveal(tester, find.widgetWithText(FilledButton, 'Sign out'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
      await settle(tester);
      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('Settings'), findsNothing);
      expect(app.cache.entries, isEmpty);
    },
  );

  testWidgets(
    'screen privacy is on from the start and can be turned off and on',
    (tester) async {
      final app = await launchApp(tester, FakeApi().handler);
      expect(app.privacy.calls, [true]);
      await tester.tap(find.text('Settings').last);
      await settle(tester);
      final toggle = find.text('Hide my numbers when I switch apps');
      await reveal(tester, toggle);
      expect(tester.widget<Switch>(find.byType(Switch).last).value, isTrue);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await settle(tester);
      await tester.tap(find.byType(Switch).last);
      await settle(tester);
      expect(app.privacy.calls, [true, false]);
      expect(
        (await app.dependencies.settingsStore.load()).protectScreen,
        isFalse,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await settle(tester);
      await tester.tap(find.byType(Switch).last);
      await settle(tester);
      expect(app.privacy.calls, [true, false, true]);
    },
  );

  testWidgets('a saved choice to allow screenshots is respected at start', (
    tester,
  ) async {
    final app = await launchApp(
      tester,
      FakeApi().handler,
      settings: {'privacy.protectScreen': 'false'},
    );
    expect(app.privacy.calls, [false]);
  });
}
