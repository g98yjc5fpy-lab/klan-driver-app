import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/format/value_format.dart';
import 'package:klan_driver/features/performance/domain/area.dart';
import 'package:klan_driver/features/performance/domain/driver.dart';
import 'package:klan_driver/features/performance/domain/measure.dart';
import 'package:klan_driver/features/performance/domain/performance.dart';
import 'package:klan_driver/features/records/domain/records_page.dart';

Map<String, Object?> measure({
  String key = 'a.b',
  Object? value = 5,
  Object? unit = 'count',
  Object? direction = 'higher_is_better',
  Object? target = 4,
}) => {
  'key': key,
  'label': 'Label',
  'value': value,
  'unit': unit,
  'target': target,
  'direction': direction,
  'band': null,
  'bands': <Object?>[],
  'notice': null,
};

Map<String, dynamic> performanceWith(List<Object?> areas, {Object? overall}) =>
    jsonDecode(
          jsonEncode({
            'data': {
              'period': {'from': '2023-12-20', 'to': '2025-05-17'},
              'overall': overall ?? measure(key: 'overall', unit: 'points'),
              'areas': areas,
            },
            'meta': {'data_as_of': '2026-12-10T11:29:31.498Z'},
          }),
        )
        as Map<String, dynamic>;

Map<String, dynamic> recordsWith(List<Object?> data, {Object? meta}) =>
    jsonDecode(
          jsonEncode({
            'data': data,
            'meta':
                meta ??
                {
                  'page': 1,
                  'pageSize': 10,
                  'total': data.length,
                  'data_as_of': '2026-12-10T11:29:31.498Z',
                },
          }),
        )
        as Map<String, dynamic>;

Map<String, Object?> driving(String id) => {
  'id': id,
  'day': '2025-05-01',
  'km': 100,
  'hours': 8,
  'trips': 2,
  'clocked_in': true,
};

void main() {
  group('the API grows or drifts', () {
    test('an area the app has never heard of is skipped, not fatal', () {
      final parsed = Performance.fromJson(
        performanceWith([
          {
            'area': 'maintenance',
            'measures': [measure()],
          },
          {
            'area': 'fuel',
            'measures': [measure()],
          },
        ]),
      );
      expect(parsed.areas.map((entry) => entry.area), [Area.fuel]);
    });

    test('an unknown unit still shows its number', () {
      final parsed = Performance.fromJson(
        performanceWith([
          {
            'area': 'fuel',
            'measures': [measure(unit: 'litres', value: 12.5)],
          },
        ]),
      );
      final shown = parsed.areas.single.measures.single;
      expect(formatValue(shown.value!, shown.unit).joined, '12.5');
    });

    test('an unknown direction gives no verdict and no crash', () {
      final parsed = Performance.fromJson(
        performanceWith([
          {
            'area': 'fuel',
            'measures': [measure(direction: 'sideways')],
          },
        ]),
      );
      final shown = parsed.areas.single.measures.single;
      expect(shown.targetMet, isNull);
      expect(shown.tone, StatusTone.unknown);
      expect(targetRule(shown), isNotEmpty);
    });

    test('one broken measure does not take its neighbours down', () {
      final parsed = Performance.fromJson(
        performanceWith([
          {
            'area': 'fuel',
            'measures': [
              measure(key: 'good.one'),
              {'key': 'broken'},
              measure(key: 'good.two'),
            ],
          },
        ]),
      );
      expect(parsed.areas.single.measures.map((m) => m.key), [
        'good.one',
        'good.two',
      ]);
    });

    test('a driver listing an unknown area still loads', () {
      final driver = Driver.fromJson({
        'data': {
          'display_name': 'Ronald Kato',
          'vehicle': null,
          'vehicle_class': null,
          'contract': null,
          'period': {'from': '2023-12-20', 'to': '2025-05-17'},
          'areas': ['fuel', 'telematics'],
        },
      });
      expect(driver.areas, [Area.fuel]);
    });

    test('a missing overall score is the one thing that is fatal', () {
      expect(
        () => Performance.fromJson(performanceWith([], overall: 'nope')),
        throwsA(isA<UnreadableResponse>()),
      );
    });

    test('a driver with no name at all falls back to a plain greeting', () {
      expect(
        () => Driver.fromJson({
          'data': {
            'display_name': null,
            'period': {'from': '2023-12-20', 'to': '2025-05-17'},
            'areas': <Object?>[],
          },
        }),
        returnsNormally,
      );
    });

    test('a record with a missing field is skipped, the page survives', () {
      final page = RecordsPage.fromJson(
        Area.driving,
        recordsWith([
          driving('r1'),
          {'id': 'r2'},
          driving('r3'),
        ]),
      );
      expect(page.items.map((r) => r.id), ['r1', 'r3']);
    });

    test('totals that arrive as whole decimals are accepted', () {
      final page = RecordsPage.fromJson(
        Area.driving,
        recordsWith(
          [driving('r1')],
          meta: {'page': 1.0, 'pageSize': 10.0, 'total': 25.0},
        ),
      );
      expect(page.total, 25);
      expect(page.isLast, isFalse);
    });

    test('a page without meta is treated as the only page', () {
      final page = RecordsPage.fromJson(Area.driving, {
        'data': [driving('r1')],
      });
      expect(page.items, hasLength(1));
      expect(page.isLast, isTrue);
    });
  });

  group('numbers at the edges', () {
    test('tiny negatives never print as minus zero', () {
      expect(plainNumber(-0.0001), '0');
      expect(formatValue(-0.0001, MeasureUnit.percent).joined, '0%');
    });

    test('rounding up to a full percent never shows 100.0', () {
      expect(formatValue(0.99996, MeasureUnit.percent).joined, '100%');
    });

    test('a trillion UGX still reads', () {
      expect(formatValue(1e12, MeasureUnit.ugx).number, '1,000,000,000,000');
    });

    test('hour of day wraps sensibly at midnight', () {
      expect(hourOfDayText(23.9999), '00:00');
      expect(hourOfDayText(-0.5), '23:30');
      expect(hourOfDayText(6.25), '06:15');
    });

    test('a target of zero is a real target', () {
      final shown = Measure.fromJson(
        measure(value: 0, target: 0, direction: 'lower_is_better'),
      );
      expect(shown.targetMet, isTrue);
      expect(shortTarget(shown), 'Target 0');
    });

    test('a negative value is shown with its sign', () {
      expect(formatValue(-12.5, MeasureUnit.km).joined, '-12.5 km');
    });
  });
}
