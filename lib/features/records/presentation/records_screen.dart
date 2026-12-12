import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/shell_state.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/failure_message.dart';
import '../../../core/format/kampala_time.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/presentation/welcome_back_sheet.dart';
import '../../performance/domain/area.dart';
import '../../performance/presentation/performance_providers.dart';
import '../../performance/presentation/widgets/area_meta.dart';
import 'record_card.dart';
import 'records_providers.dart';

class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  String? _from;
  String? _to;
  bool _custom = false;

  RecordsFilter _filter(Area area) {
    final period = ref.read(performanceProvider).value?.period;
    return RecordsFilter(
      area: area,
      from: _custom ? _from : period?.from,
      to: _custom ? _to : period?.to,
    );
  }

  Future<void> _pickDates() async {
    final period = ref.read(performanceProvider).value?.period;
    final first = parseDay(period?.from) ?? DateTime(2024);
    final last = parseDay(period?.to) ?? DateTime.now();
    final current = DateTimeRange(
      start: parseDay(_custom ? _from : period?.from) ?? first,
      end: parseDay(_custom ? _to : period?.to) ?? last,
    );
    final wide = DateTime(first.year - 1);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: wide,
      lastDate: last.isAfter(DateTime.now()) ? last : DateTime.now(),
      initialDateRange: current,
      helpText: 'Choose dates',
      saveText: 'Show these dates',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _custom = true;
      _from = isoDay(picked.start);
      _to = isoDay(picked.end);
    });
  }

  @override
  Widget build(BuildContext context) {
    final area = ref.watch(recordsAreaProvider);
    final performance = ref.watch(performanceProvider);
    if (!performance.hasValue && performance.refreshing) {
      return const Center(child: CircularProgressIndicator());
    }
    final filter = _filter(area);
    final records = ref.watch(recordsProvider(filter));
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final meta = areaMeta(area);
    final from = filter.from;
    final to = filter.to;

    final notifier = ref.read(recordsProvider(filter).notifier);
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.metrics.pagePadding,
            20,
            context.metrics.pagePadding,
            4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Records', style: textTheme.headlineLarge),
              ),
              Text(
                'Newest first',
                style: textTheme.bodyLarge?.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
        SizedBox(
          height: context.metrics.minTarget + 28,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: context.metrics.pagePadding,
              vertical: 12,
            ),
            children: [
              for (final entry in Area.values) ...[
                _AreaChip(
                  area: entry,
                  selected: entry == area,
                  onTap: () =>
                      ref.read(recordsAreaProvider.notifier).choose(entry),
                ),
                const SizedBox(width: 10),
              ],
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.metrics.pagePadding,
          ),
          child: Material(
            color: palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: palette.outline,
                width: palette.borderWidth,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: _pickDates,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: context.metrics.minTarget + 8,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 24,
                        color: palette.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              from != null && to != null
                                  ? dayRangeText(from, to)
                                  : 'All dates',
                              style: textTheme.titleMedium,
                            ),
                            Text(
                              records.total == null
                                  ? meta.title
                                  : '${records.total} '
                                        '${meta.title.toLowerCase()} records',
                              style: textTheme.bodyMedium?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Change',
                        style: textTheme.labelLarge?.copyWith(
                          color: palette.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: header),
          _Body(filter: filter, state: records, onChangeDates: _pickDates),
        ],
      ),
    );
  }
}

class _AreaChip extends StatefulWidget {
  const _AreaChip({
    required this.area,
    required this.selected,
    required this.onTap,
  });

  final Area area;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_AreaChip> createState() => _AreaChipState();
}

class _AreaChipState extends State<_AreaChip> {
  @override
  void initState() {
    super.initState();
    if (widget.selected) _bringIntoView();
  }

  @override
  void didUpdateWidget(covariant _AreaChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) _bringIntoView();
  }

  void _bringIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final meta = areaMeta(widget.area);
    final selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: meta.title,
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.primary : palette.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? palette.primary : palette.outline,
            width: 2,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.metrics.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 20, color: palette.onPrimary),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    meta.title,
                    style: textTheme.labelLarge?.copyWith(
                      color: selected ? palette.onPrimary : palette.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.filter,
    required this.state,
    required this.onChangeDates,
  });

  final RecordsFilter filter;
  final RecordsState state;
  final VoidCallback onChangeDates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(recordsProvider(filter).notifier);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    if (state.loadingFirst && !state.hasItems) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    final failure = state.failure;
    if (failure != null && !state.hasItems) {
      final message = describeFailure(failure);
      final ended = failure is SessionEnded || failure is AccessTokenRejected;
      return SliverFillRemaining(
        child: ErrorView(
          message: message,
          onAction: ended ? () => showWelcomeBack(context) : notifier.refresh,
          secondaryLabel: message.screen == ErrorScreen.noAccess
              ? 'Sign out'
              : null,
          onSecondary: ref.read(dependenciesProvider).auth.signOut,
        ),
      );
    }
    if (state.isEmpty) {
      return SliverPadding(
        padding: EdgeInsets.all(context.metrics.pagePadding),
        sliver: SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: palette.outline,
                width: palette.borderWidth,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: palette.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 40,
                    color: palette.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'No records in these dates',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Try a wider range, or look at another area above.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onChangeDates,
                    child: const Text('Change dates'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        context.metrics.pagePadding,
        8,
        context.metrics.pagePadding,
        24,
      ),
      sliver: SliverList.builder(
        itemCount: state.items.length + 1,
        itemBuilder: (context, index) {
          if (index < state.items.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RecordCard(record: state.items[index]),
            );
          }
          return _Footer(
            state: state,
            onMore: notifier.loadMore,
            onRetry: notifier.loadMore,
          );
        },
      ),
    );
  }
}

class _Footer extends StatefulWidget {
  const _Footer({
    required this.state,
    required this.onMore,
    required this.onRetry,
  });

  final RecordsState state;
  final Future<void> Function() onMore;
  final Future<void> Function() onRetry;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  @override
  void initState() {
    super.initState();
    _maybeLoad();
  }

  @override
  void didUpdateWidget(covariant _Footer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeLoad();
  }

  void _maybeLoad() {
    final state = widget.state;
    if (state.hasMore && !state.loadingMore && state.moreFailure == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onMore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final state = widget.state;
    if (state.moreFailure != null) {
      final message = describeFailure(
        state.moreFailure!,
        const FailureContext(hasSavedData: true),
      );
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.warningBackground,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.wifi_off_outlined, color: palette.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "We couldn't load more",
                        style: textTheme.titleMedium,
                      ),
                      Text(
                        '${message.snackbar.isEmpty ? '' : 'What you have seen is saved. '}'
                        'Check your signal and try again.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: widget.onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (state.loadingMore || state.hasMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text("You've seen everything", style: textTheme.bodySmall),
      ),
    );
  }
}
