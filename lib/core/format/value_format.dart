import '../../features/performance/domain/measure.dart';

class FormattedValue {
  const FormattedValue({required this.number, required this.unit});

  final String number;
  final String unit;

  String get joined =>
      unit.isEmpty ? number : (unit == '%' ? '$number$unit' : '$number $unit');
}

String groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

String plainNumber(double value, {int maxDecimals = 1}) {
  final factor = _pow10(maxDecimals);
  final rounded = (value * factor).round() / factor;
  final negative = rounded < 0;
  final absolute = rounded.abs();
  final whole = absolute.truncate();
  final fraction = absolute - whole;
  var text = groupThousands(whole.toString());
  if (fraction > 0 && maxDecimals > 0) {
    final decimals = fraction
        .toStringAsFixed(maxDecimals)
        .substring(2)
        .replaceFirst(RegExp(r'0+$'), '');
    if (decimals.isNotEmpty) text = '$text.$decimals';
  }
  return negative && text != '0' ? '-$text' : text;
}

int _pow10(int exponent) {
  var result = 1;
  for (var index = 0; index < exponent; index++) {
    result *= 10;
  }
  return result;
}

String hourOfDayText(double value) {
  var minutes = (value * 60).round();
  minutes = ((minutes % 1440) + 1440) % 1440;
  final hours = (minutes ~/ 60).toString().padLeft(2, '0');
  final rest = (minutes % 60).toString().padLeft(2, '0');
  return '$hours:$rest';
}

FormattedValue formatValue(double value, MeasureUnit unit) => switch (unit) {
  MeasureUnit.percent => FormattedValue(
    number: plainNumber(value * 100),
    unit: '%',
  ),
  MeasureUnit.count => FormattedValue(
    number: plainNumber(value, maxDecimals: 0),
    unit: '',
  ),
  MeasureUnit.km => FormattedValue(number: plainNumber(value), unit: 'km'),
  MeasureUnit.kmPerLitre => FormattedValue(
    number: plainNumber(value),
    unit: 'km per litre',
  ),
  MeasureUnit.kmPerHour => FormattedValue(
    number: plainNumber(value),
    unit: 'km/h',
  ),
  MeasureUnit.hours => FormattedValue(
    number: plainNumber(value),
    unit: 'hours',
  ),
  MeasureUnit.hourOfDay => FormattedValue(
    number: hourOfDayText(value),
    unit: '',
  ),
  MeasureUnit.points => FormattedValue(
    number: plainNumber(value),
    unit: 'points',
  ),
  MeasureUnit.ugx => FormattedValue(
    number: plainNumber(value, maxDecimals: 0),
    unit: 'UGX',
  ),
  MeasureUnit.days => FormattedValue(number: plainNumber(value), unit: 'days'),
  MeasureUnit.other => FormattedValue(number: plainNumber(value), unit: ''),
};

String valueSummary(Measure measure) {
  final value = measure.value;
  if (value == null) return 'No data yet';
  final formatted = formatValue(value, measure.unit);
  if (measure.unit == MeasureUnit.ugx) return 'UGX ${formatted.number}';
  return formatted.joined;
}

String targetText(Measure measure) {
  final target = measure.target;
  if (target == null) return '';
  final wholeUnit =
      measure.unit == MeasureUnit.count || measure.unit == MeasureUnit.days;
  final adjusted = !wholeUnit
      ? target
      : (measure.direction == Direction.higherIsBetter
            ? target.ceilToDouble()
            : target.floorToDouble());
  final formatted = formatValue(adjusted, measure.unit);
  return measure.unit == MeasureUnit.ugx
      ? 'UGX ${formatted.number}'
      : formatted.joined;
}

String targetRule(Measure measure) {
  if (measure.target == null) return '';
  final text = targetText(measure);
  return switch (measure.direction) {
    Direction.higherIsBetter => 'Higher is better · Target $text or more',
    Direction.lowerIsBetter =>
      measure.unit == MeasureUnit.count
          ? 'Lower is better · Target $text or fewer'
          : 'Lower is better · Target $text or lower',
    Direction.unknown => 'Target $text',
  };
}

String shortTarget(Measure measure) {
  if (measure.target == null) return 'No target set';
  return 'Target ${targetText(measure)}';
}

String? targetGap(Measure measure) {
  final value = measure.value;
  final target = measure.target;
  if (value == null || target == null) return null;
  if (measure.unit != MeasureUnit.points) return null;
  final gap = value - target;
  if (gap.abs() < 0.0000001) return 'on target';
  final amount = plainNumber(gap.abs());
  return gap > 0 ? '$amount points above' : '$amount points below';
}
