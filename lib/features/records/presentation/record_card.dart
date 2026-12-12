import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/format/kampala_time.dart';
import '../../../core/format/value_format.dart';
import '../../../core/format/words.dart';
import '../../../core/widgets/status_chip.dart';
import '../../performance/domain/measure.dart';
import '../domain/area_record.dart';

class _Facts {
  const _Facts({
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.toneLabel,
    required this.lines,
  });

  final String title;
  final String subtitle;
  final StatusTone tone;
  final String toneLabel;
  final List<String> lines;
}

_Facts _factsFor(AreaRecord record) => switch (record) {
  DeliveryRecord() => _Facts(
    title: record.facility ?? record.client ?? 'Delivery',
    subtitle: [
      if (record.client != null && record.client != record.facility)
        record.client!,
      momentText(record.deliveredAt),
    ].join('\n'),
    tone: switch (record.timing) {
      'on_time' => StatusTone.good,
      'acceptable' => StatusTone.warning,
      'late' => StatusTone.bad,
      _ => StatusTone.unknown,
    },
    toneLabel: switch (record.timing) {
      'on_time' => 'On time',
      'acceptable' => 'Acceptable',
      'late' => 'Late',
      _ => 'No timing',
    },
    lines: [
      record.podAvailable ? 'Proof of delivery' : 'No proof yet',
      if (record.lastMile) 'Last mile',
      if (record.score != null) 'Score ${plainNumber(record.score!)}',
    ],
  ),
  CompletionRecord() => _Facts(
    title: record.client ?? 'Trip',
    subtitle: record.startedAt == null
        ? 'Start time unknown'
        : momentText(record.startedAt!),
    tone: record.cancelled
        ? StatusTone.bad
        : (record.delivered ? StatusTone.good : StatusTone.warning),
    toneLabel: record.cancelled
        ? 'Cancelled'
        : (record.delivered
              ? 'Delivered'
              : (record.closed ? 'Closed' : 'In progress')),
    lines: [
      '${record.facilitiesDelivered} of ${record.facilitiesLoaded} stops',
      if (record.lastMile) 'Last mile',
    ],
  ),
  FuelRecord() => _Facts(
    title: record.kind == 'sudden_drop'
        ? 'Sudden fuel drop'
        : prettyWords(record.check, fallback: 'Fuel check'),
    subtitle: dayText(record.day),
    tone: switch (record.severity) {
      'red' => StatusTone.bad,
      'amber' => StatusTone.warning,
      _ => StatusTone.unknown,
    },
    toneLabel: switch (record.severity) {
      'red' => 'Serious',
      'amber' => 'Check',
      _ => 'Noted',
    },
    lines: [
      if (record.litresDropped != null)
        '${plainNumber(record.litresDropped!)} litres dropped',
      if (record.status != null) prettyWords(record.status),
      if (record.readingValid == false) 'Reading not valid',
    ],
  ),
  SafetyRecord() => _Facts(
    title: prettyWords(
      record.type,
      fallback: record.kind == 'incident' ? 'Incident' : 'Violation',
    ),
    subtitle: [
      dayText(record.day),
      if (record.time != null) record.time!,
    ].join(' · '),
    tone: switch (record.incidentSeverity) {
      'severe' => StatusTone.bad,
      'moderate' => StatusTone.warning,
      'minor' => StatusTone.good,
      _ => record.kind == 'violation' ? StatusTone.warning : StatusTone.unknown,
    },
    toneLabel: record.kind == 'incident'
        ? prettyWords(record.incidentSeverity, fallback: 'Incident')
        : 'Violation',
    lines: [
      if (record.maxSpeedKmh != null)
        'Top speed ${plainNumber(record.maxSpeedKmh!)} km/h',
      if (record.penaltyPoints != null)
        '${record.penaltyPoints} penalty points',
      if (record.actionTaken != null)
        'Action: ${prettyWords(record.actionTaken)}',
      if (record.actionStatus != null) prettyWords(record.actionStatus),
      if (record.incidentStatus != null) prettyWords(record.incidentStatus),
    ],
  ),
  DrivingRecord() => _Facts(
    title: dayText(record.day),
    subtitle:
        '${plainNumber(record.km)} km · '
        '${plainNumber(record.hours)} hours',
    tone: record.clockedIn ? StatusTone.good : StatusTone.unknown,
    toneLabel: record.clockedIn ? 'Clocked in' : 'Not clocked in',
    lines: ['${record.trips} ${record.trips == 1 ? 'trip' : 'trips'}'],
  ),
  AttendanceRecord() => _Facts(
    title: dayText(record.day),
    subtitle: [
      if (record.clockIn != null) 'In ${record.clockIn}',
      if (record.clockOut != null) 'Out ${record.clockOut}',
    ].join(' · '),
    tone: record.hours == null ? StatusTone.unknown : StatusTone.good,
    toneLabel: record.hours == null
        ? 'No clock-out'
        : '${plainNumber(record.hours!)} hours',
    lines: const [],
  ),
  AllowanceRecord() => _Facts(
    title: dayText(record.day),
    subtitle: '${record.vehicle} · ${plainNumber(record.km)} km',
    tone: switch (record.qualifies) {
      true => StatusTone.good,
      false => StatusTone.warning,
      null => StatusTone.unknown,
    },
    toneLabel: switch (record.qualifies) {
      true => 'Qualified',
      false => 'Did not qualify',
      null => 'Not decided',
    },
    lines: [
      if (record.distanceNeededKm != null)
        'Needed ${plainNumber(record.distanceNeededKm!)} km',
      if (record.earnedUgx != null)
        'Earned UGX ${plainNumber(record.earnedUgx!.toDouble(), maxDecimals: 0)}',
    ],
  ),
};

class RecordCard extends StatelessWidget {
  const RecordCard({required this.record, super.key});

  final AreaRecord record;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final facts = _factsFor(record);
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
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
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(facts.title, style: textTheme.titleLarge),
                      if (facts.subtitle.isNotEmpty)
                        Text(
                          facts.subtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                StatusChip(tone: facts.tone, label: facts.toneLabel),
              ],
            ),
            if (facts.lines.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final line in facts.lines)
                    Text(line, style: textTheme.bodyMedium),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
