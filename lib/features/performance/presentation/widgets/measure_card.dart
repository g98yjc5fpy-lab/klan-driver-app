import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/format/value_format.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/measure.dart';
import 'band_ladder.dart';

class MeasureCard extends StatelessWidget {
  const MeasureCard({required this.measure, super.key});

  final Measure measure;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final value = measure.value;
    final formatted = value == null ? null : formatValue(value, measure.unit);
    final rule = targetRule(measure);
    final notice = measure.notice;
    final hasBand = measure.band != null;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: palette.outline,
            width: palette.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(measure.label, style: textTheme.titleLarge),
                if (value == null)
                  const StatusChip(tone: StatusTone.unknown, label: 'No data')
                else if (measure.tone == StatusTone.unknown)
                  const StatusChip(tone: StatusTone.unknown, label: 'No target')
                else
                  StatusChip(
                    tone: measure.tone,
                    label: toneLabel(palette, measure),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (formatted == null)
              Text(
                'No data yet',
                style: textTheme.headlineMedium?.copyWith(color: palette.muted),
              )
            else
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 8,
                children: [
                  Text(
                    formatted.number,
                    style: textTheme.displayLarge?.copyWith(fontSize: 48),
                  ),
                  if (formatted.unit.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        formatted.unit,
                        style: textTheme.bodyLarge?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    ),
                ],
              ),
            if (rule.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    measure.direction == Direction.lowerIsBetter
                        ? Icons.arrow_downward
                        : Icons.arrow_upward,
                    size: 20,
                    color: palette.muted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(rule, style: textTheme.bodyMedium)),
                ],
              ),
            ],
            if (hasBand && measure.bands.length > 1) ...[
              const SizedBox(height: 12),
              BandLadder(measure: measure),
            ],
            if (notice != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 22, color: palette.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(notice, style: textTheme.bodyMedium)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
