import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/app/theme/app_theme.dart';
import 'package:klan_driver/app/theme/brand_palette.dart';
import 'package:klan_driver/app/theme/display_settings.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/error/failure_message.dart';
import 'package:klan_driver/core/widgets/error_view.dart';
import 'package:klan_driver/core/widgets/truck_scene.dart';

import '../../support/fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  final failures = <Failure>[
    const NoConnection(),
    const AccountForbidden(),
    const Unexpected(),
  ];

  for (final failure in failures) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '${failure.runtimeType} at text scale $scale shows a Klan truck and fits',
        (tester) async {
          tester.view.devicePixelRatio = 2;
          tester.view.physicalSize = const Size(640, 1136);
          addTearDown(tester.view.reset);
          final message = describeFailure(failure);
          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(BrandPalette.light, TextSize.normal),
              home: MediaQuery(
                data: MediaQueryData(
                  size: const Size(320, 568),
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: ErrorView(message: message, onAction: () {}),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          final scene = tester.widget<TruckScene>(find.byType(TruckScene));
          expect(scene.screen, message.screen);
          expect(find.byType(Image), findsOneWidget);
          expect(find.text(message.title), findsOneWidget);
          expect(
            find.bySemanticsLabel('Klan Logistics'),
            findsNothing,
            reason: 'the picture is decoration only',
          );
        },
      );
    }
  }
}
