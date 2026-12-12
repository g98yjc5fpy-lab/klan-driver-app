import 'dart:convert';

Map<String, Object?> m(
  String key,
  String unit, {
  Object? value,
  Object? target,
  String direction = 'higher_is_better',
  String? level,
  String? bandLabel,
  List<Map<String, Object?>> bands = const [],
  String? notice,
}) => {
  'key': key,
  'label': key.split('.').last.replaceAll('_', ' '),
  'value': value,
  'unit': unit,
  'target': target,
  'direction': direction,
  'band': level == null ? null : {'level': level, 'label': bandLabel},
  'bands': bands,
  'notice': notice,
};

Map<String, Object?> liveShapedPayload() => {
  'data': {
    'period': {'from': '2023-12-20', 'to': '2025-05-17'},
    'overall': m(
      'overall.score',
      'points',
      value: 91,
      level: 'excellent',
      bandLabel: 'Excellent',
      bands: [
        {'level': 'excellent', 'from': 85},
        {'level': 'good', 'from': 70},
        {'level': 'average', 'from': 55},
        {'level': 'poor', 'from': null},
      ],
    ),
    'areas': [
      {
        'area': 'deliveries',
        'measures': [
          m('deliveries.on_time_rate', 'percent', value: 0.94, target: 0.9),
          m(
            'deliveries.late_rate',
            'percent',
            value: 0.08,
            target: 0.05,
            direction: 'lower_is_better',
          ),
          m(
            'deliveries.pod_quality',
            'points',
            notice: 'POD quality (the photo check) is not measured yet.',
          ),
        ],
      },
      {
        'area': 'completion',
        'measures': [
          m(
            'completion.trips_completed',
            'count',
            value: 300,
            target: 456.8378,
          ),
          m(
            'completion.success_rate',
            'percent',
            value: 1,
            level: 'excellent',
            bandLabel: 'Excellent',
            bands: [
              {'level': 'excellent', 'from': 0.95},
              {'level': 'good', 'from': 0.85},
              {'level': 'average', 'from': 0.7},
              {'level': 'poor', 'from': null},
            ],
          ),
          m(
            'completion.delivery_rate',
            'percent',
            value: 0.9,
            level: 'green',
            bands: [
              {'level': 'green', 'from': 0.8},
              {'level': 'yellow', 'from': 0.6},
              {'level': 'red', 'from': null},
            ],
          ),
        ],
      },
      {
        'area': 'fuel',
        'measures': [
          m('fuel.km_per_litre', 'km_per_litre', value: 9.5),
          m(
            'fuel.exceptions',
            'count',
            value: 5,
            target: 33.8398,
            direction: 'lower_is_better',
          ),
        ],
      },
      {
        'area': 'safety',
        'measures': [
          m(
            'safety.incidents',
            'count',
            value: 0,
            target: 0,
            direction: 'lower_is_better',
          ),
        ],
      },
      {
        'area': 'driving',
        'measures': [
          m(
            'driving.average_speed',
            'km_per_hour',
            value: 20.5,
            level: 'negative',
            bands: [
              {'level': 'positive', 'from': 40},
              {'level': 'neutral', 'from': 25},
              {'level': 'negative', 'from': null},
            ],
          ),
        ],
      },
      {
        'area': 'attendance',
        'measures': [
          m(
            'attendance.average_clock_in',
            'hour_of_day',
            value: 6.25,
            target: 6,
            direction: 'lower_is_better',
          ),
          m('attendance.days_clocked_in', 'days', value: 400, target: 372.2382),
        ],
      },
      {
        'area': 'allowance',
        'measures': [m('allowance.amount_earned', 'ugx', value: 1250000)],
      },
    ],
  },
};

String liveShapedBody() => jsonEncode({
  ...liveShapedPayload(),
  'meta': {'data_as_of': '2026-12-10T11:29:31.498Z'},
});

Map<String, Object?> _record(String area, int index) {
  final day = '2025-05-${(17 - index).toString().padLeft(2, '0')}';
  switch (area) {
    case 'deliveries':
      return {
        'id': 'd$index',
        'trip_id': 't$index',
        'facility': [
          'Mulago Pharmacy',
          'Entebbe Road Depot',
          'Kireka Wholesale',
        ][index % 3],
        'client': [
          'Nile Breweries',
          'Uganda Baati',
          'Roofings Group',
        ][index % 3],
        'last_mile': index.isEven,
        'delivered_at': '${day}T09:20:00Z',
        'due_day': day,
        'timing': ['on_time', 'acceptable', 'late'][index % 3],
        'pod_available': index % 3 != 2,
        'score': 96 - index * 4,
      };
    case 'completion':
      return {
        'id': 'c$index',
        'started_at': '${day}T05:10:00Z',
        'delivered': index != 1,
        'cancelled': index == 1,
        'closed': true,
        'last_mile': false,
        'client': 'Nile Breweries',
        'facilities_loaded': 6,
        'facilities_delivered': index == 1 ? 0 : 6 - index,
      };
    case 'fuel':
      return {
        'id': 'f$index',
        'kind': index == 1 ? 'sudden_drop' : 'exception',
        'day': day,
        'check': 'telemetry_gap',
        'severity': index == 1 ? 'red' : 'amber',
        'status': 'open',
        'litres_dropped': index == 1 ? 38.5 : null,
        'reading_valid': null,
      };
    case 'safety':
      return {
        'id': 's$index',
        'kind': 'violation',
        'day': day,
        'time': '12:1$index',
        'type': ['Harsh Braking', 'Speeding', 'Harsh Cornering'][index % 3],
        'max_speed_kmh': 88 + index,
        'penalty_points': 2,
        'action_taken': index == 0 ? 'warning_issued' : null,
        'action_status': index == 0 ? 'completed' : null,
        'incident_status': null,
        'incident_severity': null,
      };
    case 'driving':
      return {
        'id': 'dr$index',
        'day': day,
        'km': 412 - index * 31,
        'hours': 9,
        'trips': 3,
        'clocked_in': index != 2,
      };
    case 'attendance':
      return {
        'id': 'a$index',
        'day': day,
        'clock_in': '05:5$index',
        'clock_out': index == 0 ? null : '18:2$index',
        'hours': index == 0 ? null : 12.5,
      };
    default:
      return {
        'id': 'al$index',
        'day': day,
        'vehicle': 'UAU 494O',
        'vehicle_class': 'truck_small',
        'km': 431.5,
        'distance_needed_km': 430,
        'qualifies': index != 1,
        'earned_ugx': index != 1 ? 25000 : 0,
      };
  }
}

String liveRecordsBody(String area, {int count = 5, int? total}) => jsonEncode({
  'data': [for (var i = 0; i < count; i++) _record(area, i)],
  'meta': {
    'page': 1,
    'pageSize': 10,
    'total': total ?? count,
    'data_as_of': '2026-12-10T11:29:31.498Z',
  },
});
