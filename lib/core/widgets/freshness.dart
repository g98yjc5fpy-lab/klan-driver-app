import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../features/auth/data/session_manager.dart';
import '../error/failure.dart';
import '../format/kampala_time.dart';
import '../state/data_state.dart';

enum FreshnessKind { fresh, offline, ended, slow }

FreshnessKind freshnessFor({
  required DataState<Object?> state,
  required SessionStatus status,
  required bool slow,
}) {
  if (status == SessionStatus.ended) return FreshnessKind.ended;
  final failure = state.failure;
  if (failure is NoConnection || failure is RequestTimedOut) {
    return FreshnessKind.offline;
  }
  if (state.refreshing && slow) return FreshnessKind.slow;
  return FreshnessKind.fresh;
}

class FreshnessStrip extends StatelessWidget {
  const FreshnessStrip({
    required this.kind,
    required this.fetchedAt,
    required this.now,
    this.onRefresh,
    this.onSignIn,
    super.key,
  });

  final FreshnessKind kind;
  final DateTime? fetchedAt;
  final DateTime Function() now;
  final VoidCallback? onRefresh;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final moment = fetchedAt;
    final when = moment == null ? null : updatedText(moment, now());
    final border = BorderSide(
      color: palette.outline,
      width: palette.borderWidth,
    );
    switch (kind) {
      case FreshnessKind.fresh:
        return _frame(
          context,
          color: palette.surface,
          side: border,
          child: InkWell(
            onTap: onRefresh,
            borderRadius: BorderRadius.circular(18),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: context.metrics.minTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(Icons.refresh, size: 22, color: palette.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        when == null ? 'Updating…' : 'Updated $when',
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      case FreshnessKind.offline:
        return _frame(
          context,
          color: palette.warningBackground,
          side: BorderSide(
            color: palette.borderWidth > 1
                ? palette.warning
                : Colors.transparent,
            width: palette.borderWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.wifi_off_outlined, size: 26, color: palette.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("You're offline", style: textTheme.titleMedium),
                      Text(
                        when == null
                            ? 'No saved numbers yet'
                            : 'Showing your data from $when',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                TextButton(onPressed: onRefresh, child: const Text('Retry')),
              ],
            ),
          ),
        );
      case FreshnessKind.ended:
        return _frame(
          context,
          color: palette.surface,
          side: border,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 26, color: palette.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            when == null
                                ? 'Showing your saved numbers'
                                : 'Last updated $when',
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            'Sign in to see your latest numbers',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onSignIn,
                  child: const Text('Update my data'),
                ),
              ],
            ),
          ),
        );
      case FreshnessKind.slow:
        return _frame(
          context,
          color: palette.surface,
          side: BorderSide(color: palette.primary, width: palette.borderWidth),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.schedule, size: 26, color: palette.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Taking longer than usual',
                        style: textTheme.titleMedium,
                      ),
                      Text(
                        'Your signal is slow. Still trying.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onRefresh,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        );
    }
  }

  Widget _frame(
    BuildContext context, {
    required Color color,
    required BorderSide side,
    required Widget child,
  }) => Semantics(
    container: true,
    liveRegion: kind != FreshnessKind.fresh,
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: side,
      ),
      child: child,
    ),
  );
}
