import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/shell_state.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/failure_message.dart';
import '../../../core/format/kampala_time.dart';
import '../../../core/format/value_format.dart';
import '../../../core/state/data_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/freshness.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/presentation/session_notice.dart';
import '../../auth/presentation/welcome_back_sheet.dart';
import '../../performance/domain/area_summary.dart';
import '../../performance/domain/performance.dart';
import '../../performance/presentation/area_screen.dart';
import '../../performance/presentation/performance_providers.dart';
import '../../performance/presentation/widgets/area_meta.dart';
import '../../performance/presentation/widgets/band_ladder.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _slowAfter = Duration(seconds: 8);

  Timer? _slowTimer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _trackSlow(ref.read(performanceProvider).refreshing);
    });
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  void _trackSlow(bool refreshing) {
    if (refreshing) {
      _slowTimer ??= Timer(_slowAfter, () {
        if (mounted) setState(() => _slow = true);
      });
    } else {
      _slowTimer?.cancel();
      _slowTimer = null;
      if (_slow) setState(() => _slow = false);
    }
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(performanceProvider.notifier).refresh(),
      ref.read(driverProvider.notifier).refresh(),
    ]);
  }

  void _maybeSnack(
    DataState<Performance>? previous,
    DataState<Performance> next,
  ) {
    final failure = next.failure;
    if (failure == null || previous?.failure != null || !next.hasValue) return;
    if (failure is NoConnection ||
        failure is RequestTimedOut ||
        failure is SessionEnded) {
      return;
    }
    final message = describeFailure(
      failure,
      const FailureContext(hasSavedData: true),
    );
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message.snackbar),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(label: 'Retry', onPressed: _refresh),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final performance = ref.watch(performanceProvider);
    final driver = ref.watch(driverProvider).value;
    final status = ref.watch(sessionStatusProvider);
    final now = ref.watch(clockProvider);
    ref.listen(performanceProvider, (previous, next) {
      _maybeSnack(previous, next);
      _trackSlow(next.refreshing);
    });

    final value = performance.value;
    if (value == null) {
      if (performance.blockedWithoutData) {
        return _blocked(performance.failure!);
      }
      return const _LoadingHome();
    }

    final kind = freshnessFor(state: performance, status: status, slow: _slow);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final period = value.period;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          context.metrics.pagePadding,
          0,
          context.metrics.pagePadding,
          24,
        ),
        children: [
          const SizedBox(height: 20),
          Row(
            children: [
              Image.asset(
                'assets/brand/klan_logo_source.png',
                height: 40,
                semanticLabel: 'Klan Logistics',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              driver == null || !driver.hasName
                  ? 'Hello'
                  : 'Hello, ${driver.firstName}',
              style: textTheme.headlineLarge?.copyWith(fontSize: 26),
            ),
          ),
          Text(
            'Your numbers for ${dayRangeText(period.from, period.to)}',
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 14),
          FreshnessStrip(
            kind: kind,
            fetchedAt: performance.fetchedAt,
            now: now,
            onRefresh: _refresh,
            onSignIn: () => showWelcomeBack(context),
          ),
          const SizedBox(height: 16),
          const SessionEndingNotice(),
          _Hero(performance: value),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text('Your areas', style: textTheme.titleLarge),
          ),
          const SizedBox(height: 12),
          if (value.areas.isEmpty)
            Text(
              'No areas to show yet. Pull down to refresh.',
              style: textTheme.bodyLarge?.copyWith(color: palette.muted),
            ),
          for (final area in value.areas) ...[
            _AreaRow(summary: AreaSummary.of(area)),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _blocked(Failure failure) {
    final message = describeFailure(failure);
    final auth = ref.read(dependenciesProvider).auth;
    final ended = failure is SessionEnded || failure is AccessTokenRejected;
    return ErrorView(
      message: message,
      onAction: ended ? () => showWelcomeBack(context) : _refresh,
      secondaryLabel: message.screen == ErrorScreen.noAccess
          ? 'Sign out'
          : null,
      onSecondary: auth.signOut,
      footnote: message.keepsRetrying
          ? "We'll also try again on our own."
          : null,
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.performance});

  final Performance performance;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final overall = performance.overall;
    final value = overall.value;
    final formatted = value == null ? null : formatValue(value, overall.unit);
    final gap = targetGap(overall);
    final target = overall.target;
    return Semantics(
      container: true,
      label: _spoken(
        overall.label,
        formatted?.joined,
        target == null ? null : shortTarget(overall),
        toneLabel(palette, overall),
      ),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: palette.purple,
          borderRadius: BorderRadius.circular(26),
          border: palette.borderWidth > 1
              ? Border.all(color: palette.outline, width: palette.borderWidth)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overall performance',
              style: textTheme.bodyLarge?.copyWith(
                color: palette.mutedOnPurple,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                if (formatted == null)
                  Text(
                    'No score yet',
                    style: textTheme.headlineMedium?.copyWith(
                      color: palette.onPurple,
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, box) => ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.bottomLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatted.number,
                              style: textTheme.displayLarge?.copyWith(
                                color: palette.onPurple,
                                fontSize: 72,
                                height: 1,
                              ),
                            ),
                            if (formatted.unit.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 10,
                                  bottom: 8,
                                ),
                                child: Text(
                                  formatted.unit,
                                  style: textTheme.titleLarge?.copyWith(
                                    color: palette.mutedOnPurple,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (overall.band != null)
                  StatusChip(
                    tone: overall.tone,
                    label: toneLabel(palette, overall),
                  ),
              ],
            ),
            if (target != null) ...[
              const SizedBox(height: 8),
              Text(
                gap == null
                    ? shortTarget(overall)
                    : '${shortTarget(overall)} · $gap',
                style: textTheme.bodyLarge?.copyWith(color: palette.onPurple),
              ),
            ],
            if (overall.bands.length > 1 && overall.band != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: BandLadder(measure: overall),
              ),
            ],
            if (overall.notice != null) ...[
              const SizedBox(height: 12),
              Text(
                overall.notice!,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.mutedOnPurple,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _spoken(String label, String? value, String? target, String status) {
    final parts = [
      label,
      if (value != null) value else 'no score yet',
      ?target,
      'Status: $status',
    ];
    return parts.join('. ');
  }
}

class _AreaRow extends ConsumerWidget {
  const _AreaRow({required this.summary});

  final AreaSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final meta = areaMeta(summary.areaMeasures.area);
    final headline = summary.headline;
    final driving = summary.driving;
    final label = driving == null ? 'No target' : toneLabel(palette, driving);
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.outline, width: palette.borderWidth),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AreaScreen(area: summary.areaMeasures.area),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.primaryContainer,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      meta.icon,
                      size: 26,
                      color: palette.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(meta.title, style: textTheme.titleLarge),
                  ),
                  Icon(Icons.chevron_right, size: 28, color: palette.muted),
                ],
              ),
              const SizedBox(height: 10),
              StatusChip(tone: summary.tone, label: label),
              if (headline != null) ...[
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                    children: [
                      TextSpan(text: '${headline.label} · '),
                      TextSpan(
                        text: valueSummary(headline),
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingHome extends StatelessWidget {
  const _LoadingHome();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget block(double height) => Container(
      height: height,
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(20),
      ),
    );
    return Semantics(
      label: 'Loading your numbers',
      child: ListView(
        padding: EdgeInsets.all(context.metrics.pagePadding),
        children: [
          block(40),
          const SizedBox(height: 20),
          block(220),
          const SizedBox(height: 24),
          block(84),
          const SizedBox(height: 12),
          block(84),
          const SizedBox(height: 12),
          block(84),
        ],
      ),
    );
  }
}
