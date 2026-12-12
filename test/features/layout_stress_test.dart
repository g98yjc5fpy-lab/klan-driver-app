import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_api.dart';
import '../support/fonts.dart';
import '../support/launch.dart';
import '../support/live_payload.dart';

class _Setup {
  const _Setup(this.name, this.size, this.systemScale, this.settings);

  final String name;
  final Size size;
  final double systemScale;
  final Map<String, String> settings;
}

const _setups = [
  _Setup('small phone, normal text', Size(640, 1136), 1.0, {}),
  _Setup('small phone, largest system text', Size(640, 1136), 2.0, {}),
  _Setup(
    'small phone, extra large setting and high contrast',
    Size(640, 1136),
    1.3,
    {'display.textSize': 'extraLarge', 'display.highContrast': 'true'},
  ),
  _Setup('common phone, dark, large setting', Size(720, 1600), 1.15, {
    'display.theme': 'dark',
    'display.textSize': 'large',
  }),
];

FakeApi _api() => FakeApi()..performance = liveShapedBody();

void main() {
  setUpAll(loadAppFonts);

  for (final setup in _setups) {
    group(setup.name, () {
      Future<void> open(WidgetTester tester, {bool guide = true}) async {
        tester.platformDispatcher.textScaleFactorTestValue = setup.systemScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await launchApp(
          tester,
          _api().handler,
          size: setup.size,
          settings: setup.settings,
          guideSeen: guide,
        );
      }

      testWidgets('home and every area open without clipping', (tester) async {
        await open(tester);
        expect(tester.takeException(), isNull);
        for (final area in [
          'Deliveries',
          'Completion',
          'Fuel',
          'Safety',
          'Driving',
          'Attendance',
          'Allowance',
        ]) {
          final finder = find.text(area);
          await tester.scrollUntilVisible(
            finder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(finder.first);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: area);
          await tester.tap(find.byTooltip('Back'));
          await settle(tester);
        }
      });

      testWidgets('records and settings open without clipping', (tester) async {
        await open(tester);
        await tester.tap(find.text('Records').last);
        await settle(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Settings').last);
        await settle(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the guide and the welcome back sheet fit', (tester) async {
        await open(tester, guide: false);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Skip'));
        await settle(tester);
      });
    });
  }
}
