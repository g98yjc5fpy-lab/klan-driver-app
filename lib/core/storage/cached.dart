import '../error/failure.dart';
import 'cache_store.dart';

class Cached<T> {
  const Cached({required this.value, required this.fetchedAt});

  final T value;
  final DateTime fetchedAt;
}

Cached<T>? readCached<T>(
  CacheEntry? entry,
  T Function(Map<String, dynamic> json) parse,
  Map<String, dynamic> Function(String body) decode,
) {
  if (entry == null) return null;
  try {
    return Cached(value: parse(decode(entry.body)), fetchedAt: entry.fetchedAt);
  } on Failure {
    return null;
  }
}
