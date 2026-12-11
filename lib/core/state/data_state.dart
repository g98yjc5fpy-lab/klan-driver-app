import '../error/failure.dart';

class DataState<T> {
  const DataState({
    this.value,
    this.fetchedAt,
    this.refreshing = false,
    this.failure,
    this.loaded = false,
  });

  final T? value;
  final DateTime? fetchedAt;
  final bool refreshing;
  final Failure? failure;
  final bool loaded;

  bool get hasValue => value != null;

  bool get isFirstLoad => !hasValue && refreshing;

  bool get blockedWithoutData => !hasValue && failure != null && !refreshing;

  DataState<T> startRefresh() => DataState(
    value: value,
    fetchedAt: fetchedAt,
    refreshing: true,
    failure: null,
    loaded: loaded,
  );

  DataState<T> succeeded(T next, DateTime at) => DataState(
    value: next,
    fetchedAt: at,
    refreshing: false,
    failure: null,
    loaded: true,
  );

  DataState<T> failed(Failure problem) => DataState(
    value: value,
    fetchedAt: fetchedAt,
    refreshing: false,
    failure: problem,
    loaded: true,
  );
}
