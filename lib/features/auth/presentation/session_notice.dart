import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/shell_state.dart';
import '../../../app/theme/app_theme.dart';
import '../data/session_manager.dart';
import 'welcome_back_sheet.dart';

const Duration endingSoonWindow = Duration(hours: 24);

final sessionEndingSoonProvider = FutureProvider.autoDispose<bool>((ref) async {
  final status = ref.watch(sessionStatusProvider);
  if (status != SessionStatus.active) return false;
  final endsAt = await ref.watch(dependenciesProvider).session.sessionEndsAt();
  if (endsAt == null) return false;
  final left = endsAt.difference(ref.watch(clockProvider)());
  return left > Duration.zero && left <= endingSoonWindow;
});

class SessionEndingNoticeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void dismiss() => state = true;
}

final sessionEndingNoticeDismissedProvider =
    NotifierProvider<SessionEndingNoticeNotifier, bool>(
      SessionEndingNoticeNotifier.new,
    );

class SessionEndingNotice extends ConsumerWidget {
  const SessionEndingNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final soon = ref.watch(sessionEndingSoonProvider).value ?? false;
    final dismissed = ref.watch(sessionEndingNoticeDismissedProvider);
    if (!soon || dismissed) return const SizedBox.shrink();
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        container: true,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: palette.outline,
              width: palette.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.schedule, size: 26, color: palette.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sign in again soon to keep your data fresh',
                      style: textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: ref
                          .read(sessionEndingNoticeDismissedProvider.notifier)
                          .dismiss,
                      child: const Text('Later'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => showWelcomeBack(context),
                      child: const Text('Sign in now'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
