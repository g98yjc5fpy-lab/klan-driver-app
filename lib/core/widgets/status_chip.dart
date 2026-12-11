import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brand_palette.dart';
import '../../features/performance/domain/measure.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({required this.tone, required this.label, super.key});

  final StatusTone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = palette.tone(tone);
    return Semantics(
      label: 'Status: $label',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(999),
          border: palette.borderWidth > 1
              ? Border.all(color: style.foreground, width: 2)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(style.icon, size: 20, color: style.foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: style.foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String toneLabel(BrandPalette palette, Measure measure) {
  final bandLabel = measure.band?.label;
  if (bandLabel != null) return bandLabel;
  if (measure.band != null) return palette.tone(measure.tone).fallbackWord;
  return measure.targetWord ?? palette.tone(measure.tone).fallbackWord;
}
