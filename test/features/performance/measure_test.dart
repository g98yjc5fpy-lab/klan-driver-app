import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/features/performance/domain/measure.dart';

Map<String, dynamic> _json({
  Object? value = 0.86,
  Object? target = 0.9,
  Object? band = const {'level': 'fair', 'label': 'Needs work'},
  Object? notice,
  String unit = 'percent',
}) => {
  'key': 'completion.success_rate',
  'label': 'Trips completed',
  'value': value,
  'unit': unit,
  'target': target,
  'direction': 'higher_is_better',
  'band': band,
  'bands': [
    {'level': 'good', 'from': 0.9},
    {'level': 'fair', 'from': 0.75},
    {'level': 'poor', 'from': null},
  ],
  'notice': notice,
};

void main() {
  test('reads a full measure', () {
    final measure = Measure.fromJson(_json());
    expect(measure.value, 0.86);
    expect(measure.unit, MeasureUnit.percent);
    expect(measure.direction, Direction.higherIsBetter);
    expect(measure.band?.label, 'Needs work');
    expect(measure.bands.last.from, isNull);
  });

  test('tone follows the position of the band, not its name', () {
    expect(
      Measure.fromJson(_json(band: {'level': 'good', 'label': null})).tone,
      StatusTone.good,
    );
    expect(Measure.fromJson(_json()).tone, StatusTone.warning);
    expect(
      Measure.fromJson(_json(band: {'level': 'poor', 'label': null})).tone,
      StatusTone.bad,
    );
  });

  test('a missing target and band is not an error', () {
    final measure = Measure.fromJson(
      _json(
        target: null,
        band: null,
        notice: 'No target is set for this measure.',
      ),
    );
    expect(measure.hasTarget, isFalse);
    expect(measure.tone, StatusTone.unknown);
    expect(measure.notice, isNotNull);
  });

  test('a missing value is allowed', () {
    expect(Measure.fromJson(_json(value: null)).hasValue, isFalse);
  });

  test('whole numbers are read as doubles', () {
    expect(Measure.fromJson(_json(value: 3, target: 5)).value, 3.0);
  });

  test('an unknown unit is kept as a plain number, a wrong type is not', () {
    expect(Measure.fromJson(_json(unit: 'parsecs')).unit, MeasureUnit.other);
    expect(
      () => Measure.fromJson(_json(value: 'high')),
      throwsA(isA<UnreadableResponse>()),
    );
    expect(() => Measure.fromJson(null), throwsA(isA<UnreadableResponse>()));
  });
}
