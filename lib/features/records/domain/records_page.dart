import '../../../core/error/failure.dart';
import '../../../core/json/json_read.dart';
import '../../performance/domain/area.dart';
import 'area_record.dart';

class RecordsPage {
  const RecordsPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.dataAsOf,
  });

  factory RecordsPage.fromJson(Area area, Map<String, dynamic> root) {
    final items = <AreaRecord>[];
    for (final entry in asList(root['data'])) {
      try {
        items.add(AreaRecord.fromJson(area, entry));
      } on UnreadableResponse {
        continue;
      }
    }
    final rawMeta = root['meta'];
    final meta = rawMeta is Map<String, dynamic>
        ? rawMeta
        : <String, dynamic>{};
    final pageSize = _positive(meta, 'pageSize') ?? items.length;
    return RecordsPage(
      items: items,
      page: _positive(meta, 'page') ?? 1,
      pageSize: pageSize,
      total: optionalInt(meta, 'total') ?? items.length,
      dataAsOf: _tryDateTime(meta, 'data_as_of'),
    );
  }

  static int? _positive(Map<String, dynamic> meta, String key) {
    try {
      final value = optionalInt(meta, key);
      return value != null && value > 0 ? value : null;
    } on UnreadableResponse {
      return null;
    }
  }

  static DateTime? _tryDateTime(Map<String, dynamic> meta, String key) {
    try {
      return optionalDateTime(meta, key);
    } on UnreadableResponse {
      return null;
    }
  }

  final List<AreaRecord> items;
  final int page;
  final int pageSize;
  final int total;
  final DateTime? dataAsOf;

  bool get isLast => page * pageSize >= total;
}
