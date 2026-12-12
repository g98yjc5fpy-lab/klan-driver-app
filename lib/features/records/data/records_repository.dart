import '../../../core/storage/cached.dart';
import '../../../core/storage/cached_fetcher.dart';
import '../../performance/data/performance_repository.dart';
import '../../performance/domain/area.dart';
import '../domain/records_page.dart';

class RecordsQuery {
  const RecordsQuery({
    required this.area,
    this.from,
    this.to,
    this.page = 1,
    this.pageSize = 10,
  });

  final Area area;
  final String? from;
  final String? to;
  final int page;
  final int pageSize;

  RecordsQuery pageAt(int next) => RecordsQuery(
    area: area,
    from: from,
    to: to,
    page: next,
    pageSize: pageSize,
  );

  String get cacheKey =>
      'records/${area.apiName}?from=${from ?? ''}&to=${to ?? ''}'
      '&page=$page&pageSize=$pageSize';

  Map<String, String> get queryParameters => {
    'page': '$page',
    'pageSize': '$pageSize',
    'from': ?from,
    'to': ?to,
  };
}

class RecordsRepository {
  RecordsRepository(this._fetcher);

  final CachedFetcher _fetcher;

  Future<Cached<RecordsPage>?> cachedPage(RecordsQuery query) async =>
      readCached(
        await _fetcher.cached(query.cacheKey),
        (json) => RecordsPage.fromJson(query.area, json),
        decodeJsonObject,
      );

  Future<Cached<RecordsPage>> refreshPage(RecordsQuery query) async {
    return _fetcher.refreshParsed(
      key: query.cacheKey,
      path: '/me/${query.area.apiName}/records',
      query: query.queryParameters,
      parse: (body) => RecordsPage.fromJson(query.area, decodeJsonObject(body)),
    );
  }
}
