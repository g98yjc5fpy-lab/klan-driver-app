import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_api.dart';
import '../../support/fonts.dart';
import '../../support/launch.dart';
import '../../support/live_payload.dart';
import '../../support/test_dependencies.dart';

String _area(Uri url) => url.pathSegments[url.pathSegments.length - 2];

void main() {
  setUpAll(loadAppFonts);

  testWidgets('every area gets its first page saved once Home has loaded', (
    tester,
  ) async {
    final api = FakeApi(recordsBody: (url) => liveRecordsBody(_area(url)))
      ..performance = liveShapedBody();
    await launchApp(tester, api.handler);
    await settle(tester);
    final asked = api.requests
        .where((url) => url.path.endsWith('/records'))
        .toList();
    expect(asked.map(_area).toSet(), {
      'deliveries',
      'completion',
      'fuel',
      'safety',
      'driving',
      'attendance',
      'allowance',
    });
    expect(asked.first.queryParameters['from'], '2023-12-20');
    expect(asked.first.queryParameters['to'], '2025-05-17');
    expect(asked.first.queryParameters['page'], '1');
  });

  testWidgets('an area never opened still shows its records with no signal', (
    tester,
  ) async {
    var offline = false;
    final api = FakeApi(recordsBody: (url) => liveRecordsBody(_area(url)))
      ..performance = liveShapedBody();
    await launchApp(tester, (request) async {
      if (offline) throw const SocketException('down');
      return api.handler(request);
    }, size: const Size(720, 1520));
    await settle(tester);
    offline = true;
    await tester.tap(find.text('Records').last);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Fuel'),
      100,
      scrollable: find.byType(Scrollable).last,
      continuous: true,
    );
    await tester.tap(find.text('Fuel').first);
    await settle(tester);
    expect(find.text('Telemetry gap'), findsWidgets);
    expect(find.text("Can't load your numbers"), findsNothing);
  });

  testWidgets('saving pages quietly gives up at the first problem', (
    tester,
  ) async {
    final api = FakeApi()..performance = liveShapedBody();
    await launchApp(tester, (request) async {
      if (request.url.path.endsWith('/records')) {
        return errorResponse(429, 'rate_limited');
      }
      return api.handler(request);
    });
    await settle(tester);
    final areas = api.requests
        .where((url) => url.path.endsWith('/records'))
        .map(_area)
        .toSet();
    expect(areas.length, lessThanOrEqualTo(1));
    expect(tester.takeException(), isNull);
  });
}
