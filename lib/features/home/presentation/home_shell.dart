import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/shell_state.dart';
import '../../../core/state/data_state.dart';
import '../../performance/domain/performance.dart';
import '../../performance/presentation/performance_providers.dart';
import '../../records/data/records_warmup.dart';
import '../../records/presentation/records_screen.dart';
import '../../settings/presentation/guide_sheet.dart';
import '../../settings/presentation/settings_screen.dart';
import 'home_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  bool _warmed = false;

  void _saveRecordsForOffline(DataState<Performance> state) {
    final performance = state.value;
    if (_warmed ||
        performance == null ||
        state.refreshing ||
        state.failure != null) {
      return;
    }
    _warmed = true;
    RecordsWarmup(ref.read(dependenciesProvider).records).saveFirstPages(
      from: performance.period.from,
      to: performance.period.to,
      stillWanted: () => mounted,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _saveRecordsForOffline(ref.read(performanceProvider));
    });
    final dependencies = ref.read(dependenciesProvider);
    if (!dependencies.guideSeen) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await dependencies.settingsStore.markGuideSeen();
        if (mounted) await showGuide(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(shellTabProvider);
    ref.listen(performanceProvider, (_, next) => _saveRecordsForOffline(next));
    return PopScope(
      canPop: tab == ShellTab.home,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) ref.read(shellTabProvider.notifier).show(ShellTab.home);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: tab.index,
            children: [
              const HomeScreen(),
              tab == ShellTab.records
                  ? const RecordsScreen()
                  : const SizedBox.shrink(),
              const SettingsScreen(),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab.index,
          onDestinationSelected: (index) =>
              ref.read(shellTabProvider.notifier).show(ShellTab.values[index]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(icon: Icon(Icons.list), label: 'Records'),
            NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
          ],
        ),
      ),
    );
  }
}
