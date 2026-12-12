import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/shell_state.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/display_settings.dart';
import '../../../core/format/kampala_time.dart';
import '../../../core/format/words.dart';
import '../../auth/data/session_manager.dart';
import '../../auth/presentation/welcome_back_sheet.dart';
import '../../performance/presentation/performance_providers.dart';
import 'guide_sheet.dart';

final savedUsernameProvider = FutureProvider<String?>(
  (ref) => ref.watch(dependenciesProvider).auth.savedUsername(),
);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final driver = ref.watch(driverProvider).value;
    final username = ref.watch(savedUsernameProvider).value;
    final settings = ref.watch(displaySettingsProvider);
    final notifier = ref.read(displaySettingsProvider.notifier);
    final performance = ref.watch(performanceProvider);
    final status = ref.watch(sessionStatusProvider);
    final now = ref.watch(clockProvider);
    final fetchedAt = performance.fetchedAt;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.metrics.pagePadding,
        20,
        context.metrics.pagePadding,
        24,
      ),
      children: [
        Semantics(
          header: true,
          child: Text('Settings', style: textTheme.headlineLarge),
        ),
        const SizedBox(height: 16),
        _Section(
          title: 'Your account',
          children: [
            _Fact(
              label: 'Name',
              value: (driver?.hasName ?? false) ? driver!.displayName : '—',
            ),
            _Fact(label: 'Username', value: username ?? '—'),
            if (driver?.vehicle != null)
              _Fact(label: 'Vehicle', value: driver!.vehicle!),
            if (driver?.vehicleClass != null)
              _Fact(
                label: 'Vehicle type',
                value: prettyWords(driver!.vehicleClass),
              ),
            if (driver?.contract != null)
              _Fact(label: 'Contract', value: driver!.contract!),
          ],
        ),
        const SizedBox(height: 20),
        _Section(
          title: 'How the app looks',
          children: [
            Text('Colours', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final choice in ThemeChoice.values)
              _Option(
                label: choice.label,
                selected: settings.theme == choice,
                onTap: () => notifier.update(settings.copyWith(theme: choice)),
              ),
            const SizedBox(height: 12),
            Text('Text size', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final size in TextSize.values)
              _Option(
                label: size.label,
                selected: settings.textSize == size,
                onTap: () => notifier.update(settings.copyWith(textSize: size)),
              ),
            const SizedBox(height: 12),
            MergeSemantics(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Extra clear colours',
                  style: textTheme.titleMedium,
                ),
                subtitle: Text(
                  'Stronger contrast and thicker outlines',
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
                value: settings.highContrast,
                onChanged: (value) =>
                    notifier.update(settings.copyWith(highContrast: value)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _Section(
          title: 'Your data',
          children: [
            Text(
              fetchedAt == null
                  ? 'Nothing saved on this phone yet.'
                  : 'Last updated ${updatedText(fetchedAt, now())}',
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Your numbers are kept on this phone so you can see them without signal.',
              style: textTheme.bodyMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 12),
            MergeSemantics(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Hide my numbers when I switch apps',
                  style: textTheme.titleMedium,
                ),
                subtitle: Text(
                  'Also stops screenshots of this app',
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
                value: settings.protectScreen,
                onChanged: (value) =>
                    notifier.update(settings.copyWith(protectScreen: value)),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                if (status == SessionStatus.ended) {
                  showWelcomeBack(context);
                } else {
                  ref.read(performanceProvider.notifier).refresh();
                  ref.read(driverProvider.notifier).refresh();
                }
              },
              child: const Text('Update my data'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _Section(
          title: 'Help',
          children: [
            OutlinedButton(
              onPressed: () => showGuide(context),
              child: const Text('Show me around again'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: palette.bad,
            foregroundColor: palette.surface,
          ),
          onPressed: () => _confirmSignOut(context, ref),
          child: const Text('Sign out'),
        ),
      ],
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'The numbers saved on this phone will be removed. '
          'You will need your username and password to come back.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Stay signed in'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(dependenciesProvider).auth.signOut();
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline, width: palette.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        container: true,
        label: '$label: $value',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: context.palette.muted,
              ),
            ),
            Text(value, style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected ? palette.primaryContainer : palette.surfaceAlt,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? palette.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: context.metrics.minTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selected ? palette.primary : palette.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
