import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/failure.dart';
import '../error/failure_message.dart';
import '../storage/cached.dart';
import 'data_state.dart';

typedef RetryDelay = Duration? Function(int attempt);

Duration? growingRetryDelay(int attempt) {
  const steps = [5, 10, 20, 40, 60];
  return Duration(seconds: steps[attempt.clamp(0, steps.length - 1)]);
}

final retryDelayProvider = Provider<RetryDelay>((ref) => growingRetryDelay);

abstract class ResourceNotifier<T> extends Notifier<DataState<T>> {
  Timer? _retryTimer;
  int _attempt = 0;

  Future<Cached<T>?> readCache();

  Future<Cached<T>> fetch();

  @override
  DataState<T> build() {
    ref.onDispose(() => _retryTimer?.cancel());
    Future<void>.microtask(_start);
    return DataState<T>(refreshing: true);
  }

  Future<void> _start() async {
    final saved = await readCache();
    if (!ref.mounted) return;
    if (saved != null) {
      state = DataState(
        value: saved.value,
        fetchedAt: saved.fetchedAt,
        refreshing: true,
        loaded: true,
      );
    }
    await refresh();
  }

  Future<void>? _running;

  Future<void> refresh({bool quiet = false}) {
    final running = _running;
    if (running != null) return running;
    final started = _refreshOnce(quiet: quiet).whenComplete(() {
      _running = null;
    });
    _running = started;
    return started;
  }

  Future<void> _refreshOnce({required bool quiet}) async {
    if (!ref.mounted) return;
    _retryTimer?.cancel();
    if (!quiet) state = state.startRefresh();
    try {
      final fresh = await fetch();
      if (!ref.mounted) return;
      _attempt = 0;
      state = state.succeeded(fresh.value, fresh.fetchedAt);
    } on Failure catch (problem) {
      _failed(problem);
    } on Object {
      _failed(const Unexpected());
    }
  }

  void _failed(Failure problem) {
    if (!ref.mounted) return;
    state = state.failed(problem);
    if (!describeFailure(problem).keepsRetrying) return;
    final delay = ref.read(retryDelayProvider)(_attempt);
    if (delay == null) return;
    _attempt++;
    _retryTimer = Timer(delay, () => refresh(quiet: true));
  }
}
