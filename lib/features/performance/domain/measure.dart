import '../../../core/error/failure.dart';

enum MeasureUnit {
  percent,
  count,
  km,
  kmPerLitre,
  kmPerHour,
  hours,
  hourOfDay,
  points,
  ugx,
  days,
  other;

  static MeasureUnit parse(Object? raw) => switch (raw) {
    'percent' => percent,
    'count' => count,
    'km' => km,
    'km_per_litre' => kmPerLitre,
    'km_per_hour' => kmPerHour,
    'hours' => hours,
    'hour_of_day' => hourOfDay,
    'points' => points,
    'ugx' => ugx,
    'days' => days,
    _ => other,
  };
}

enum Direction {
  higherIsBetter,
  lowerIsBetter,
  unknown;

  static Direction parse(Object? raw) => switch (raw) {
    'higher_is_better' => higherIsBetter,
    'lower_is_better' => lowerIsBetter,
    _ => unknown,
  };
}

enum StatusTone { good, warning, bad, unknown }

class BandLevel {
  const BandLevel({required this.level, required this.from});

  factory BandLevel.fromJson(Map<String, dynamic> json) {
    final level = json['level'];
    final from = json['from'];
    if (level is! String || (from != null && from is! num)) {
      throw const UnreadableResponse();
    }
    return BandLevel(level: level, from: (from as num?)?.toDouble());
  }

  final String level;
  final double? from;
}

class Band {
  const Band({required this.level, required this.label});

  static Band? fromJson(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map<String, dynamic>) throw const UnreadableResponse();
    final level = raw['level'];
    final label = raw['label'];
    if (level is! String || (label != null && label is! String)) {
      throw const UnreadableResponse();
    }
    return Band(level: level, label: label as String?);
  }

  final String level;
  final String? label;
}

class Measure {
  const Measure({
    required this.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.target,
    required this.direction,
    required this.band,
    required this.bands,
    required this.notice,
  });

  factory Measure.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) throw const UnreadableResponse();
    final key = raw['key'];
    final label = raw['label'];
    final value = raw['value'];
    final target = raw['target'];
    final notice = raw['notice'];
    final bands = raw['bands'];
    if (key is! String ||
        label is! String ||
        (value != null && value is! num) ||
        (target != null && target is! num) ||
        (notice != null && notice is! String) ||
        bands is! List<dynamic>) {
      throw const UnreadableResponse();
    }
    return Measure(
      key: key,
      label: label,
      value: (value as num?)?.toDouble(),
      unit: MeasureUnit.parse(raw['unit']),
      target: (target as num?)?.toDouble(),
      direction: Direction.parse(raw['direction']),
      band: Band.fromJson(raw['band']),
      bands: [
        for (final entry in bands)
          if (entry is Map<String, dynamic>)
            BandLevel.fromJson(entry)
          else
            throw const UnreadableResponse(),
      ],
      notice: notice as String?,
    );
  }

  final String key;
  final String label;
  final double? value;
  final MeasureUnit unit;
  final double? target;
  final Direction direction;
  final Band? band;
  final List<BandLevel> bands;
  final String? notice;

  bool get hasValue => value != null;

  bool get hasTarget => target != null;

  bool? get targetMet {
    final current = value;
    final goal = target;
    if (current == null || goal == null) return null;
    return switch (direction) {
      Direction.higherIsBetter => current >= goal,
      Direction.lowerIsBetter => current <= goal,
      Direction.unknown => null,
    };
  }

  String? get targetWord => switch (targetMet) {
    null => null,
    true => 'On target',
    false =>
      direction == Direction.higherIsBetter ? 'Below target' : 'Above target',
  };

  StatusTone get tone {
    final current = band;
    if (current != null && bands.isNotEmpty) {
      final index = bands.indexWhere((entry) => entry.level == current.level);
      if (index >= 0) return toneForPosition(index, bands.length);
    }
    return switch (targetMet) {
      null => StatusTone.unknown,
      true => StatusTone.good,
      false => StatusTone.bad,
    };
  }
}

StatusTone toneForPosition(int index, int count) {
  if (index == 0) return StatusTone.good;
  if (index >= count - 1) return StatusTone.bad;
  return index / (count - 1) < 0.5 ? StatusTone.good : StatusTone.warning;
}
