import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../core/error/failure.dart';
import '../../performance/domain/area.dart';
import '../data/records_repository.dart';
import '../domain/area_record.dart';
import '../domain/records_page.dart';

@immutable
class RecordsFilter {
  const RecordsFilter({required this.area, this.from, this.to});

  final Area area;
  final String? from;
  final String? to;

  RecordsFilter copyWith({Area? area, String? from, String? to}) =>
      RecordsFilter(
        area: area ?? this.area,
        from: from ?? this.from,
        to: to ?? this.to,
      );

  RecordsQuery query({int page = 1}) =>
      RecordsQuery(area: area, from: from, to: to, page: page);

  @override
  bool operator ==(Object other) =>
      other is RecordsFilter &&
      other.area == area &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(area, from, to);
}

@immutable
class RecordsState {
  const RecordsState({
    this.items = const [],
    this.total,
    this.page = 0,
    this.fetchedAt,
    this.loadingFirst = true,
    this.loadingMore = false,
    this.failure,
    this.moreFailure,
  });

  final List<AreaRecord> items;
  final int? total;
  final int page;
  final DateTime? fetchedAt;
  final bool loadingFirst;
  final bool loadingMore;
  final Failure? failure;
  final Failure? moreFailure;

  bool get hasItems => items.isNotEmpty;

  bool get isEmpty => !loadingFirst && failure == null && items.isEmpty;

  bool get hasMore => total != null && items.length < total!;

  RecordsState copyWith({
    List<AreaRecord>? items,
    int? total,
    int? page,
    DateTime? fetchedAt,
    bool? loadingFirst,
    bool? loadingMore,
    Failure? failure,
    Failure? moreFailure,
    bool clearFailure = false,
    bool clearMoreFailure = false,
  }) => RecordsState(
    items: items ?? this.items,
    total: total ?? this.total,
    page: page ?? this.page,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    loadingFirst: loadingFirst ?? this.loadingFirst,
    loadingMore: loadingMore ?? this.loadingMore,
    failure: clearFailure ? null : (failure ?? this.failure),
    moreFailure: clearMoreFailure ? null : (moreFailure ?? this.moreFailure),
  );
}

class RecordsNotifier extends Notifier<RecordsState> {
  RecordsNotifier(this.filter);

  final RecordsFilter filter;

  RecordsRepository get _repository => ref.read(dependenciesProvider).records;

  @override
  RecordsState build() {
    Future<void>.microtask(_start);
    return const RecordsState();
  }

  Future<void> _start() async {
    final saved = await _repository.cachedPage(filter.query());
    if (!ref.mounted) return;
    if (saved != null) {
      state = RecordsState(
        items: saved.value.items,
        total: saved.value.total,
        page: saved.value.page,
        fetchedAt: saved.fetchedAt,
        loadingFirst: true,
      );
    }
    await refresh();
  }

  Future<void>? _running;

  Future<void> refresh() {
    final running = _running;
    if (running != null) return running;
    final started = _refreshOnce().whenComplete(() {
      _running = null;
    });
    _running = started;
    return started;
  }

  Future<void> _refreshOnce() async {
    if (!ref.mounted) return;
    state = state.copyWith(loadingFirst: true, clearFailure: true);
    try {
      final fresh = await _repository.refreshPage(filter.query());
      if (!ref.mounted) return;
      state = RecordsState(
        items: fresh.value.items,
        total: fresh.value.total,
        page: fresh.value.page,
        fetchedAt: fresh.fetchedAt,
        loadingFirst: false,
      );
    } on Failure catch (problem) {
      if (!ref.mounted) return;
      state = state.copyWith(loadingFirst: false, failure: problem);
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(loadingFirst: false, failure: const Unexpected());
    }
  }

  Future<void> loadMore() async {
    if (state.loadingMore || state.loadingFirst || !state.hasMore) return;
    state = state.copyWith(loadingMore: true, clearMoreFailure: true);
    final query = filter.query(page: state.page + 1);
    try {
      final next = await _fetchPage(query);
      if (!ref.mounted) return;
      final known = {for (final item in state.items) item.id};
      final added = [
        for (final item in next.items)
          if (known.add(item.id)) item,
      ];
      final items = [...state.items, ...added];
      state = state.copyWith(
        items: items,
        total: added.isEmpty ? items.length : next.total,
        page: next.page,
        loadingMore: false,
      );
    } on Failure catch (problem) {
      if (!ref.mounted) return;
      state = state.copyWith(loadingMore: false, moreFailure: problem);
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingMore: false,
        moreFailure: const Unexpected(),
      );
    }
  }

  Future<RecordsPage> _fetchPage(RecordsQuery query) async {
    try {
      return (await _repository.refreshPage(query)).value;
    } on Failure {
      final saved = await _repository.cachedPage(query);
      if (saved != null) return saved.value;
      rethrow;
    }
  }
}

final recordsProvider =
    NotifierProvider.family<RecordsNotifier, RecordsState, RecordsFilter>(
      RecordsNotifier.new,
    );
