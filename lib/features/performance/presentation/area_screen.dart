import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/shell_state.dart';
import '../../../app/theme/app_theme.dart';
import '../domain/area.dart';
import '../domain/area_summary.dart';
import '../domain/measure.dart';
import 'performance_providers.dart';
import 'widgets/area_meta.dart';
import 'widgets/measure_card.dart';

class AreaScreen extends ConsumerWidget {
  const AreaScreen({required this.area, super.key});

  final Area area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final meta = areaMeta(area);
    final areaMeasures = ref
        .watch(performanceProvider)
        .value
        ?.measuresFor(area);
    final summary = areaMeasures == null ? null : AreaSummary.of(areaMeasures);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: context.metrics.minTarget + 16,
        leading: IconButton(
          tooltip: 'Back',
          constraints: BoxConstraints.tightFor(
            width: context.metrics.minTarget,
            height: context.metrics.minTarget,
          ),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(meta.title, style: textTheme.headlineMedium),
      ),
      body: summary == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Nothing to show here yet.',
                  style: textTheme.bodyLarge,
                ),
              ),
            )
          : SafeArea(
              child: ListView(
                padding: EdgeInsets.all(context.metrics.pagePadding),
                children: [
                  _Headline(area: area, summary: summary),
                  const SizedBox(height: 16),
                  for (final measure in summary.areaMeasures.measures) ...[
                    MeasureCard(measure: measure),
                    const SizedBox(height: 14),
                  ],
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: context.metrics.buttonHeight + 8,
                    ),
                    child: OutlinedButton(
                      onPressed: () {
                        ref.read(recordsAreaProvider.notifier).choose(area);
                        ref
                            .read(shellTabProvider.notifier)
                            .show(ShellTab.records);
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'See ${meta.title.toLowerCase()} records',
                              textAlign: TextAlign.start,
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.area, required this.summary});

  final Area area;
  final AreaSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final style = palette.tone(summary.tone);
    final meta = areaMeta(area);
    final headline = switch (summary.tone) {
      StatusTone.good => 'On track',
      StatusTone.warning => 'Needs work',
      StatusTone.bad => 'Behind target',
      StatusTone.unknown => 'No status yet',
    };
    final total = summary.measureCount;
    final judged = summary.judgedCount;
    final detail = switch (summary.tone) {
      StatusTone.unknown => 'Nothing here is measured against a target yet',
      _ when summary.attentionCount > 0 =>
        '${summary.attentionCount} of $total '
            '${total == 1 ? 'measure' : 'measures'} '
            '${summary.attentionCount == 1 ? 'needs' : 'need'} your attention',
      _ when judged == total =>
        'All $total ${total == 1 ? 'measure is' : 'measures are'} on track',
      _ => '$judged of $total measures have a target, and all are on track',
    };
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(24),
          border: palette.borderWidth > 1
              ? Border.all(color: style.foreground, width: 2)
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(meta.icon, size: 30, color: style.foreground),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(headline, style: textTheme.titleLarge),
                  Text(detail, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
