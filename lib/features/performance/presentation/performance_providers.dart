import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../core/state/data_state.dart';
import '../../../core/state/resource_notifier.dart';
import '../../../core/storage/cached.dart';
import '../domain/driver.dart';
import '../domain/performance.dart';

class PerformanceNotifier extends ResourceNotifier<Performance> {
  @override
  Future<Cached<Performance>?> readCache() =>
      ref.read(dependenciesProvider).performance.cachedPerformance();

  @override
  Future<Cached<Performance>> fetch() =>
      ref.read(dependenciesProvider).performance.refreshPerformance();
}

class DriverNotifier extends ResourceNotifier<Driver> {
  @override
  Future<Cached<Driver>?> readCache() =>
      ref.read(dependenciesProvider).performance.cachedDriver();

  @override
  Future<Cached<Driver>> fetch() =>
      ref.read(dependenciesProvider).performance.refreshDriver();
}

final performanceProvider =
    NotifierProvider<PerformanceNotifier, DataState<Performance>>(
      PerformanceNotifier.new,
    );

final driverProvider = NotifierProvider<DriverNotifier, DataState<Driver>>(
  DriverNotifier.new,
);
