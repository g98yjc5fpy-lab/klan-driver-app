import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/format/kampala_time.dart';
import 'package:klan_driver/core/format/value_format.dart';
import 'package:klan_driver/features/performance/domain/measure.dart';

Measure _measure({
  required double? value,
  required MeasureUnit unit,
  double? target,
  Direction direction = Direction.higherIsBetter,
}) => Measure(
  key: 'k',
  label: 'l',
  value: value,
  unit: unit,
  target: target,
  direction: direction,
  band: null,
  bands: const [],
  notice: null,
);

void main() {
  group('values', () {
    test('percentages arrive as fractions and show as percent', () {
      expect(formatValue(0.86, MeasureUnit.percent).joined, '86%');
      expect(formatValue(0.945, MeasureUnit.percent).joined, '94.5%');
      expect(formatValue(1, MeasureUnit.percent).joined, '100%');
    });

    test('numbers are grouped and trimmed', () {
      expect(formatValue(1842, MeasureUnit.km).joined, '1,842 km');
      expect(
        formatValue(7.8, MeasureUnit.kmPerLitre).joined,
        '7.8 km per litre',
      );
      expect(formatValue(96, MeasureUnit.kmPerHour).joined, '96 km/h');
      expect(formatValue(3, MeasureUnit.count).joined, '3');
      expect(formatValue(640000, MeasureUnit.ugx).number, '640,000');
      expect(formatValue(8.0, MeasureUnit.hours).joined, '8 hours');
    });

    test('hour of day reads as a clock time', () {
      expect(formatValue(7.5, MeasureUnit.hourOfDay).number, '07:30');
      expect(formatValue(14, MeasureUnit.hourOfDay).number, '14:00');
      expect(formatValue(23.99, MeasureUnit.hourOfDay).number, '23:59');
    });

    test('a missing value says no data yet', () {
      expect(
        valueSummary(_measure(value: null, unit: MeasureUnit.km)),
        'No data yet',
      );
    });

    test('money is written with its currency first', () {
      expect(
        valueSummary(_measure(value: 640000, unit: MeasureUnit.ugx)),
        'UGX 640,000',
      );
    });
  });

  group('targets', () {
    test('higher is better reads as or more', () {
      final measure = _measure(
        value: 0.9,
        unit: MeasureUnit.percent,
        target: 0.95,
      );
      expect(targetRule(measure), 'Higher is better · Target 95% or more');
    });

    test('lower is better reads as fewer for counts, lower otherwise', () {
      expect(
        targetRule(
          _measure(
            value: 3,
            unit: MeasureUnit.count,
            target: 2,
            direction: Direction.lowerIsBetter,
          ),
        ),
        'Lower is better · Target 2 or fewer',
      );
      expect(
        targetRule(
          _measure(
            value: 96,
            unit: MeasureUnit.kmPerHour,
            target: 80,
            direction: Direction.lowerIsBetter,
          ),
        ),
        'Lower is better · Target 80 km/h or lower',
      );
    });

    test('no target gives no rule', () {
      expect(targetRule(_measure(value: 1, unit: MeasureUnit.km)), '');
      expect(
        shortTarget(_measure(value: 1, unit: MeasureUnit.km)),
        'No target set',
      );
    });

    test('points show how far above or below target', () {
      expect(
        targetGap(_measure(value: 82, unit: MeasureUnit.points, target: 80)),
        '2 points above',
      );
      expect(
        targetGap(_measure(value: 78.5, unit: MeasureUnit.points, target: 80)),
        '1.5 points below',
      );
      expect(
        targetGap(_measure(value: 80, unit: MeasureUnit.points, target: 80)),
        'on target',
      );
      expect(
        targetGap(_measure(value: 0.8, unit: MeasureUnit.percent, target: 0.9)),
        isNull,
      );
    });
  });

  group('Kampala time', () {
    test('times are shown on the Kampala clock, three hours ahead of UTC', () {
      final moment = DateTime.parse('2026-12-09T11:20:00Z');
      expect(clockText(toKampala(moment)), '14:20');
    });

    test('an offset in the reply is respected', () {
      final moment = DateTime.parse('2026-12-09T14:20:00+03:00');
      expect(momentText(moment), 'Wed 9 Dec 2026 · 14:20');
    });

    test('a late UTC evening is already tomorrow in Kampala', () {
      final moment = DateTime.parse('2026-12-09T22:30:00Z');
      expect(momentText(moment), 'Thu 10 Dec 2026 · 01:30');
    });

    test('days and ranges are readable', () {
      expect(dayText('2026-11-29'), 'Sun 29 Nov 2026');
      expect(dayRangeText('2026-11-01', '2026-11-30'), '1 Nov – 30 Nov 2026');
      expect(dayText(null), 'Date unknown');
      expect(dayText('soon'), 'Date unknown');
      expect(isoDay(DateTime.utc(2026, 3, 5)), '2026-03-05');
    });

    test('last updated is friendly', () {
      final now = DateTime.parse('2026-12-11T09:00:00Z');
      expect(
        updatedText(DateTime.parse('2026-12-11T05:12:00Z'), now),
        'today 08:12',
      );
      expect(
        updatedText(DateTime.parse('2026-12-09T11:30:00Z'), now),
        'Wed 14:30',
      );
      expect(
        updatedText(DateTime.parse('2026-11-20T11:30:00Z'), now),
        '20 Nov 14:30',
      );
    });
  });
}
