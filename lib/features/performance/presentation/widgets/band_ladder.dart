import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/format/words.dart';
import '../../domain/measure.dart';

class LadderSegment {
  const LadderSegment({required this.label, required this.tone});

  final String label;
  final StatusTone tone;
}

List<LadderSegment> ladderSegments(Measure measure) {
  final count = measure.bands.length;
  final segments = <LadderSegment>[];
  for (var index = count - 1; index >= 0; index--) {
    final level = measure.bands[index].level;
    segments.add(
      LadderSegment(
        label: prettyWords(level, fallback: level),
        tone: toneForPosition(index, count),
      ),
    );
  }
  return segments;
}

double? markerPosition(Measure measure) {
  final value = measure.value;
  final band = measure.band;
  if (value == null || band == null || measure.bands.isEmpty) return null;
  final count = measure.bands.length;
  final index = measure.bands.indexWhere((entry) => entry.level == band.level);
  if (index < 0) return null;
  final lower = measure.bands[index].from;
  final upper = index == 0 ? null : measure.bands[index - 1].from;
  var within = 0.5;
  if (lower != null && upper != null && upper != lower) {
    within = ((value - lower) / (upper - lower)).clamp(0.08, 0.92);
  }
  final fromLeft = count - 1 - index;
  return (fromLeft + within) / count;
}

class BandLadder extends StatelessWidget {
  const BandLadder({required this.measure, this.onSurface = true, super.key});

  final Measure measure;
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    if (measure.bands.length < 2) return const SizedBox.shrink();
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final segments = ladderSegments(measure);
    final marker = markerPosition(measure);
    return Semantics(
      container: true,
      label: _spoken(segments),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 24,
            child: LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      top: 6,
                      bottom: 6,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < segments.length; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            Expanded(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: palette
                                      .tone(segments[i].tone)
                                      .foreground,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (marker != null)
                      Positioned(
                        left: width * marker - 11,
                        top: 1,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: palette.text,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.surface,
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(color: palette.text, spreadRadius: 2),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      segments[i].label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _spoken(List<LadderSegment> segments) {
    final levels = segments.map((entry) => entry.label).join(', ');
    final current = measure.band?.label ?? measure.band?.level;
    return current == null
        ? 'Levels from lowest to highest: $levels'
        : 'Levels from lowest to highest: $levels. You are at $current.';
  }
}
