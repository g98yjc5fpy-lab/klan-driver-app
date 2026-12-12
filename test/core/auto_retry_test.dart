import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/state/data_state.dart';
import 'package:klan_driver/core/state/resource_notifier.dart';
import 'package:klan_driver/core/storage/cached.dart';

class _Script {
  _Script(this.outcomes);

  final List<Object> outcomes;
  int calls = 0;
}

class _Thing extends ResourceNotifier<String> {
  _Thing(this.script);

  final _Script script;

  @override
  Future<Cached<String>?> readCache() async => null;

  @override
  Future<Cached<String>> fetch() async {
    final next =
        script.outcomes[script.calls.clamp(0, script.outcomes.length - 1)];
    script.calls++;
    if (next is Failure) throw next;
    return Cached(value: next as String, fetchedAt: DateTime.utc(2026, 12, 11));
  }
}

NotifierProvider<_Thing, DataState<String>> _provider(_Script script) =>
    NotifierProvider<_Thing, DataState<String>>(() => _Thing(script));

ProviderContainer _container(
  NotifierProvider<_Thing, DataState<String>> provider,
  RetryDelay delay,
) {
  final container = ProviderContainer(
    overrides: [retryDelayProvider.overrideWithValue(delay)],
  );
  addTearDown(container.dispose);
  container.listen(provider, (_, _) {});
  return container;
}

Future<void> _wait() => Future<void>.delayed(const Duration(milliseconds: 120));

void main() {
  test('a dropped connection is retried quietly until it works', () async {
    final script = _Script([const NoConnection(), const NoConnection(), 'ok']);
    final provider = _provider(script);
    final container = _container(
      provider,
      (_) => const Duration(milliseconds: 10),
    );
    await _wait();
    final state = container.read(provider);
    expect(state.value, 'ok');
    expect(state.failure, isNull);
    expect(script.calls, 3);
  });

  test(
    'retries do not flash the loading state while the failure stands',
    () async {
      final script = _Script([const NoConnection()]);
      final provider = _provider(script);
      final container = _container(
        provider,
        (_) => const Duration(milliseconds: 10),
      );
      final seen = <bool>[];
      var failedOnce = false;
      container.listen(provider, (_, next) {
        if (failedOnce) seen.add(next.refreshing);
        if (next.failure != null) failedOnce = true;
      });
      await _wait();
      expect(script.calls, greaterThan(2));
      expect(seen.where((refreshing) => refreshing), isEmpty);
      expect(container.read(provider).failure, isA<NoConnection>());
    },
  );

  test('a failure that retrying cannot fix is not retried', () async {
    final script = _Script([const AccountForbidden()]);
    final provider = _provider(script);
    final container = _container(
      provider,
      (_) => const Duration(milliseconds: 10),
    );
    await _wait();
    expect(script.calls, 1);
    expect(container.read(provider).failure, isA<AccountForbidden>());
  });

  test('retrying can be turned off', () async {
    final script = _Script([const NoConnection()]);
    final provider = _provider(script);
    _container(provider, (_) => null);
    await _wait();
    expect(script.calls, 1);
  });

  test('delays grow and then stop growing', () {
    final delays = [
      for (var i = 0; i < 8; i++) growingRetryDelay(i)!.inSeconds,
    ];
    expect(delays, [5, 10, 20, 40, 60, 60, 60, 60]);
  });
}
