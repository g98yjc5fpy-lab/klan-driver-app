import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> measureJson({
  required String key,
  required String label,
  required double? value,
  required String unit,
  double? target,
  String direction = 'higher_is_better',
  String? level,
  String? bandLabel,
  String? notice,
  List<Map<String, Object?>>? bands,
}) => {
  'key': key,
  'label': label,
  'value': value,
  'unit': unit,
  'target': target,
  'direction': direction,
  'band': level == null ? null : {'level': level, 'label': bandLabel},
  'bands':
      bands ??
      (level == null
          ? <Map<String, Object?>>[]
          : [
              {'level': 'good', 'from': 90},
              {'level': 'fair', 'from': 75},
              {'level': 'poor', 'from': null},
            ]),
  'notice': notice,
};

String performanceBody() => jsonEncode({
  'data': {
    'period': {'from': '2026-11-01', 'to': '2026-11-30'},
    'overall': measureJson(
      key: 'overall.score',
      label: 'Overall performance',
      value: 82,
      unit: 'points',
      target: 80,
      level: 'good',
      bandLabel: 'Good',
    ),
    'areas': [
      {
        'area': 'deliveries',
        'measures': [
          measureJson(
            key: 'deliveries.on_time',
            label: 'On-time deliveries',
            value: 0.94,
            unit: 'percent',
            target: 0.9,
            level: 'good',
            bandLabel: 'Good',
          ),
        ],
      },
      {
        'area': 'safety',
        'measures': [
          measureJson(
            key: 'safety.speeding',
            label: 'Speeding events',
            value: 3,
            unit: 'count',
            target: 2,
            direction: 'lower_is_better',
            level: 'poor',
            bandLabel: 'Needs work',
          ),
          measureJson(
            key: 'safety.incidents',
            label: 'Incidents',
            value: null,
            unit: 'count',
            notice: 'No incidents were reported in this period.',
          ),
        ],
      },
      {
        'area': 'allowance',
        'measures': [
          measureJson(
            key: 'allowance.earned',
            label: 'Earned this period',
            value: 640000,
            unit: 'ugx',
            notice: 'No target has been set for this yet.',
          ),
        ],
      },
    ],
  },
  'meta': {'data_as_of': '2026-12-10T21:00:00+03:00'},
});

String driverBody() => jsonEncode({
  'data': {
    'display_name': 'Ronald Kato',
    'vehicle': 'Truck 7',
    'vehicle_class': 'Heavy',
    'contract': 'Full time',
    'period': {'from': '2026-11-01', 'to': '2026-11-30'},
    'areas': ['deliveries', 'safety', 'allowance'],
  },
  'meta': {'data_as_of': '2026-12-10T21:00:00+03:00'},
});

String deliveriesBody({int count = 2, int total = 2, int page = 1}) =>
    jsonEncode({
      'data': [
        for (var i = 0; i < count; i++)
          {
            'id': 'd$page-$i',
            'trip_id': 't$i',
            'facility': 'Facility ${page * 10 + i}',
            'client': 'Client C',
            'last_mile': i.isEven,
            'delivered_at': '2026-11-29T11:20:00Z',
            'due_day': '2026-11-29',
            'timing': i.isEven ? 'on_time' : 'late',
            'pod_available': i.isEven,
            'score': 96,
          },
      ],
      'meta': {
        'page': page,
        'pageSize': 10,
        'total': total,
        'data_as_of': '2026-12-10T21:00:00+03:00',
      },
    });

http.Response tokens() => http.Response(
  jsonEncode({
    'access_token': 'access-1',
    'token_type': 'Bearer',
    'expires_in': 900,
    'refresh_token': 'refresh-1',
    'refresh_expires_in': 345600,
  }),
  200,
);

class FakeApi {
  FakeApi({this.recordsBody});

  String Function(Uri url)? recordsBody;
  String? performance;
  Object? failAll;
  int performanceCalls = 0;
  final List<Uri> requests = [];

  MockClientHandler get handler => (request) async {
    requests.add(request.url);
    final failure = failAll;
    if (failure != null) throw failure;
    final path = request.url.path.replaceFirst('/test/v1', '');
    if (path == '/auth/login' || path == '/auth/refresh') return tokens();
    if (path == '/me') return http.Response(driverBody(), 200);
    if (path == '/me/performance') {
      performanceCalls++;
      return http.Response(
        performance ?? performanceBody(),
        200,
        headers: {'etag': 'p$performanceCalls'},
      );
    }
    if (path.startsWith('/me/') && path.endsWith('/records')) {
      final build = recordsBody ?? (_) => deliveriesBody();
      return http.Response(build(request.url), 200);
    }
    return http.Response('{}', 404);
  };
}
