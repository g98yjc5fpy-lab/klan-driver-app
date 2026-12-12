import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/performance/domain/area.dart';

enum ShellTab { home, records, settings }

class ShellTabNotifier extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.home;

  void show(ShellTab tab) => state = tab;
}

final shellTabProvider = NotifierProvider<ShellTabNotifier, ShellTab>(
  ShellTabNotifier.new,
);

class RecordsAreaNotifier extends Notifier<Area> {
  @override
  Area build() => Area.deliveries;

  void choose(Area area) => state = area;
}

final recordsAreaProvider = NotifierProvider<RecordsAreaNotifier, Area>(
  RecordsAreaNotifier.new,
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
