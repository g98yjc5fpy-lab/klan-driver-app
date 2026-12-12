import '../../../core/error/failure.dart';
import '../../../core/json/json_read.dart';
import 'area.dart';
import 'measure.dart';

class Period {
  const Period({required this.from, required this.to});

  factory Period.fromJson(Object? raw) {
    final json = asObject(raw);
    return Period(
      from: requireString(json, 'from'),
      to: requireString(json, 'to'),
    );
  }

  final String from;
  final String to;
}

class AreaMeasures {
  const AreaMeasures({required this.area, required this.measures});

  final Area area;
  final List<Measure> measures;
}

class Performance {
  const Performance({
    required this.period,
    required this.overall,
    required this.areas,
    required this.dataAsOf,
  });

  factory Performance.fromJson(Map<String, dynamic> root) {
    final data = asObject(root['data']);
    final meta = root['meta'];
    return Performance(
      period: Period.fromJson(data['period']),
      overall: Measure.fromJson(data['overall']),
      areas: _readAreas(data['areas']),
      dataAsOf: meta is Map<String, dynamic>
          ? optionalDateTime(meta, 'data_as_of')
          : null,
    );
  }

  static List<AreaMeasures> _readAreas(Object? raw) {
    final areas = <AreaMeasures>[];
    for (final entry in asList(raw)) {
      if (entry is! Map<String, dynamic>) continue;
      final area = Area.tryParse(entry['area']);
      if (area == null) continue;
      final measures = <Measure>[];
      final listed = entry['measures'];
      if (listed is List<dynamic>) {
        for (final item in listed) {
          try {
            measures.add(Measure.fromJson(item));
          } on UnreadableResponse {
            continue;
          }
        }
      }
      areas.add(AreaMeasures(area: area, measures: measures));
    }
    return areas;
  }

  final Period period;
  final Measure overall;
  final List<AreaMeasures> areas;
  final DateTime? dataAsOf;

  AreaMeasures? measuresFor(Area area) {
    for (final entry in areas) {
      if (entry.area == area) return entry;
    }
    return null;
  }
}
