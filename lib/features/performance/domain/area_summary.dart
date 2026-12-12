import 'measure.dart';
import 'performance.dart';

class AreaSummary {
  const AreaSummary({
    required this.areaMeasures,
    required this.tone,
    required this.driving,
    required this.attentionCount,
  });

  factory AreaSummary.of(AreaMeasures areaMeasures) {
    Measure? driving;
    var tone = StatusTone.unknown;
    var attention = 0;
    for (final measure in areaMeasures.measures) {
      final next = measure.tone;
      if (next == StatusTone.unknown) continue;
      if (next == StatusTone.bad || next == StatusTone.warning) attention++;
      if (_rank(next) > _rank(tone)) {
        tone = next;
        driving = measure;
      }
    }
    return AreaSummary(
      areaMeasures: areaMeasures,
      tone: tone,
      driving: driving,
      attentionCount: attention,
    );
  }

  final AreaMeasures areaMeasures;
  final StatusTone tone;
  final Measure? driving;
  final int attentionCount;

  Measure? get headline =>
      driving ??
      (areaMeasures.measures.isEmpty ? null : areaMeasures.measures.first);

  int get measureCount => areaMeasures.measures.length;

  int get judgedCount => areaMeasures.measures
      .where((measure) => measure.tone != StatusTone.unknown)
      .length;

  static int _rank(StatusTone tone) => switch (tone) {
    StatusTone.unknown => 0,
    StatusTone.good => 1,
    StatusTone.warning => 2,
    StatusTone.bad => 3,
  };
}
