import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/format/words.dart';
import 'package:klan_driver/features/performance/domain/area.dart';
import 'package:klan_driver/features/performance/domain/area_summary.dart';
import 'package:klan_driver/features/performance/domain/measure.dart';
import 'package:klan_driver/features/performance/domain/performance.dart';
import 'package:klan_driver/features/performance/presentation/widgets/band_ladder.dart';

Measure _measure(String level, {double? value = 80, String? key}) =>
    Measure.fromJson({
      'key': key ?? 'x.$level',
      'label': 'Label $level',
      'value': value,
      'unit': 'percent',
      'target': 0.9,
      'direction': 'higher_is_better',
      'band': {'level': level, 'label': null},
      'bands': [
        {'level': 'good', 'from': 90},
        {'level': 'fair', 'from': 70},
        {'level': 'poor', 'from': null},
      ],
      'notice': null,
    });

AreaMeasures _area(List<Measure> measures) =>
    AreaMeasures(area: Area.safety, measures: measures);

void main() {
  group('AreaSummary', () {
    test('takes the worst tone and counts what needs attention', () {
      final summary = AreaSummary.of(
        _area([_measure('good'), _measure('fair'), _measure('poor')]),
      );
      expect(summary.tone, StatusTone.bad);
      expect(summary.attentionCount, 2);
      expect(summary.measureCount, 3);
      expect(summary.driving?.band?.level, 'poor');
    });

    test('all good means nothing needs attention', () {
      final summary = AreaSummary.of(_area([_measure('good')]));
      expect(summary.tone, StatusTone.good);
      expect(summary.attentionCount, 0);
    });

    test('an area with no bands is unknown, not good', () {
      final summary = AreaSummary.of(
        _area([
          Measure.fromJson({
            'key': 'a.b',
            'label': 'A',
            'value': 5,
            'unit': 'count',
            'target': null,
            'direction': 'higher_is_better',
            'band': null,
            'bands': <Object?>[],
            'notice': null,
          }),
        ]),
      );
      expect(summary.tone, StatusTone.unknown);
      expect(summary.driving, isNull);
      expect(summary.headline, isNotNull);
    });

    test('an empty area has no headline', () {
      final summary = AreaSummary.of(_area([]));
      expect(summary.headline, isNull);
      expect(summary.tone, StatusTone.unknown);
    });
  });

  group('band ladder', () {
    test('runs worst to best and labels from the API names', () {
      final segments = ladderSegments(_measure('good'));
      expect(segments.map((s) => s.label), ['Poor', 'Fair', 'Good']);
      expect(segments.map((s) => s.tone), [
        StatusTone.bad,
        StatusTone.warning,
        StatusTone.good,
      ]);
    });

    test('the marker sits inside the segment of its own band', () {
      final good = markerPosition(_measure('good', value: 95))!;
      final fair = markerPosition(_measure('fair', value: 80))!;
      final poor = markerPosition(_measure('poor', value: 40))!;
      expect(poor, lessThan(1 / 3));
      expect(fair, inInclusiveRange(1 / 3, 2 / 3));
      expect(good, greaterThan(2 / 3));
      expect(good, lessThanOrEqualTo(1));
    });

    test('no value or no band means no marker', () {
      expect(markerPosition(_measure('good', value: null)), isNull);
    });
  });

  group('prettyWords', () {
    test('turns API words into plain text', () {
      expect(prettyWords('harsh_braking'), 'Harsh braking');
      expect(prettyWords(null, fallback: 'Incident'), 'Incident');
      expect(prettyWords('  '), '');
    });
  });
}
