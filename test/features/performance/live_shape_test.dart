import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/app/theme/brand_palette.dart';
import 'package:klan_driver/core/format/kampala_time.dart';
import 'package:klan_driver/core/format/value_format.dart';
import 'package:klan_driver/core/widgets/status_chip.dart';
import 'package:klan_driver/features/performance/domain/area.dart';
import 'package:klan_driver/features/performance/domain/area_summary.dart';
import 'package:klan_driver/features/performance/domain/measure.dart';
import 'package:klan_driver/features/performance/domain/performance.dart';
import 'package:klan_driver/features/performance/presentation/widgets/band_ladder.dart';

import '../../support/live_payload.dart';

Measure _find(Performance performance, Area area, String key) => performance
    .measuresFor(area)!
    .measures
    .firstWhere((measure) => measure.key == key);

void main() {
  final performance = Performance.fromJson(liveShapedPayload());

  test('every area and unit in the live payload is understood', () {
    expect(performance.areas.map((a) => a.area), Area.values);
    expect(performance.period.from, '2023-12-20');
  });

  test('a period that crosses years shows both years', () {
    expect(
      dayRangeText(performance.period.from, performance.period.to),
      '20 Dec 2023 – 17 May 2025',
    );
  });

  test('without a band, status comes from the API target', () {
    final onTime = _find(
      performance,
      Area.deliveries,
      'deliveries.on_time_rate',
    );
    expect(onTime.tone, StatusTone.good);
    expect(toneLabel(BrandPalette.light, onTime), 'On target');
    final late = _find(performance, Area.deliveries, 'deliveries.late_rate');
    expect(late.tone, StatusTone.bad);
    expect(toneLabel(BrandPalette.light, late), 'Above target');
    final clockIn = _find(
      performance,
      Area.attendance,
      'attendance.average_clock_in',
    );
    expect(toneLabel(BrandPalette.light, clockIn), 'Above target');
    final trips = _find(
      performance,
      Area.completion,
      'completion.trips_completed',
    );
    expect(toneLabel(BrandPalette.light, trips), 'Below target');
  });

  test('a zero target with zero events counts as met', () {
    final incidents = _find(performance, Area.safety, 'safety.incidents');
    expect(incidents.tone, StatusTone.good);
  });

  test('nothing to judge stays neutral', () {
    final pod = _find(performance, Area.deliveries, 'deliveries.pod_quality');
    expect(pod.tone, StatusTone.unknown);
    final money = _find(performance, Area.allowance, 'allowance.amount_earned');
    expect(money.tone, StatusTone.unknown);
  });

  test('four named bands split into two good, one warning, one bad', () {
    final overall = performance.overall;
    expect(ladderSegments(overall).map((s) => s.tone), [
      StatusTone.bad,
      StatusTone.warning,
      StatusTone.good,
      StatusTone.good,
    ]);
    expect(overall.tone, StatusTone.good);
    expect(toneLabel(BrandPalette.light, overall), 'Excellent');
  });

  test('bands with colour or plain names use position, not the name', () {
    final green = _find(
      performance,
      Area.completion,
      'completion.delivery_rate',
    );
    expect(green.tone, StatusTone.good);
    expect(toneLabel(BrandPalette.light, green), 'Good');
    final speed = _find(performance, Area.driving, 'driving.average_speed');
    expect(speed.tone, StatusTone.bad);
    expect(ladderSegments(speed).map((s) => s.label), [
      'Negative',
      'Neutral',
      'Positive',
    ]);
  });

  test('fractional targets for whole things are rounded the safe way', () {
    final trips = _find(
      performance,
      Area.completion,
      'completion.trips_completed',
    );
    expect(targetRule(trips), 'Higher is better · Target 457 or more');
    final exceptions = _find(performance, Area.fuel, 'fuel.exceptions');
    expect(targetRule(exceptions), 'Lower is better · Target 33 or fewer');
    final days = _find(
      performance,
      Area.attendance,
      'attendance.days_clocked_in',
    );
    expect(shortTarget(days), 'Target 373 days');
  });

  test('a whole number sent for a percent is read as a fraction', () {
    final success = _find(
      performance,
      Area.completion,
      'completion.success_rate',
    );
    expect(valueSummary(success), '100%');
  });

  test('an area judged only by targets still gets a status', () {
    final deliveries = AreaSummary.of(
      performance.measuresFor(Area.deliveries)!,
    );
    expect(deliveries.tone, StatusTone.bad);
    expect(deliveries.attentionCount, 1);
    expect(deliveries.driving?.key, 'deliveries.late_rate');
  });

  test('clock-in hours of day read as a time', () {
    final clockIn = _find(
      performance,
      Area.attendance,
      'attendance.average_clock_in',
    );
    expect(valueSummary(clockIn), '06:15');
  });
}
