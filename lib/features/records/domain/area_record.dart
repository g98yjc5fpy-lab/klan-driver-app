import '../../../core/json/json_read.dart';
import '../../performance/domain/area.dart';

sealed class AreaRecord {
  const AreaRecord({required this.id});

  factory AreaRecord.fromJson(Area area, Object? raw) {
    final json = asObject(raw);
    return switch (area) {
      Area.deliveries => DeliveryRecord._read(json),
      Area.completion => CompletionRecord._read(json),
      Area.fuel => FuelRecord._read(json),
      Area.safety => SafetyRecord._read(json),
      Area.driving => DrivingRecord._read(json),
      Area.attendance => AttendanceRecord._read(json),
      Area.allowance => AllowanceRecord._read(json),
    };
  }

  final String id;
}

final class DeliveryRecord extends AreaRecord {
  const DeliveryRecord({
    required super.id,
    required this.tripId,
    required this.facility,
    required this.client,
    required this.lastMile,
    required this.deliveredAt,
    required this.dueDay,
    required this.timing,
    required this.podAvailable,
    required this.score,
  });

  factory DeliveryRecord._read(Map<String, dynamic> json) => DeliveryRecord(
    id: requireString(json, 'id'),
    tripId: requireString(json, 'trip_id'),
    facility: optionalString(json, 'facility'),
    client: optionalString(json, 'client'),
    lastMile: requireBool(json, 'last_mile'),
    deliveredAt: requireDateTime(json, 'delivered_at'),
    dueDay: optionalString(json, 'due_day'),
    timing: optionalString(json, 'timing'),
    podAvailable: requireBool(json, 'pod_available'),
    score: optionalDouble(json, 'score'),
  );

  final String tripId;
  final String? facility;
  final String? client;
  final bool lastMile;
  final DateTime deliveredAt;
  final String? dueDay;
  final String? timing;
  final bool podAvailable;
  final double? score;
}

final class CompletionRecord extends AreaRecord {
  const CompletionRecord({
    required super.id,
    required this.startedAt,
    required this.delivered,
    required this.cancelled,
    required this.closed,
    required this.lastMile,
    required this.client,
    required this.facilitiesLoaded,
    required this.facilitiesDelivered,
  });

  factory CompletionRecord._read(Map<String, dynamic> json) => CompletionRecord(
    id: requireString(json, 'id'),
    startedAt: optionalDateTime(json, 'started_at'),
    delivered: requireBool(json, 'delivered'),
    cancelled: requireBool(json, 'cancelled'),
    closed: requireBool(json, 'closed'),
    lastMile: requireBool(json, 'last_mile'),
    client: optionalString(json, 'client'),
    facilitiesLoaded: requireInt(json, 'facilities_loaded'),
    facilitiesDelivered: requireInt(json, 'facilities_delivered'),
  );

  final DateTime? startedAt;
  final bool delivered;
  final bool cancelled;
  final bool closed;
  final bool lastMile;
  final String? client;
  final int facilitiesLoaded;
  final int facilitiesDelivered;
}

final class FuelRecord extends AreaRecord {
  const FuelRecord({
    required super.id,
    required this.kind,
    required this.day,
    required this.check,
    required this.severity,
    required this.status,
    required this.litresDropped,
    required this.readingValid,
  });

  factory FuelRecord._read(Map<String, dynamic> json) => FuelRecord(
    id: requireString(json, 'id'),
    kind: requireString(json, 'kind'),
    day: optionalString(json, 'day'),
    check: optionalString(json, 'check'),
    severity: optionalString(json, 'severity'),
    status: optionalString(json, 'status'),
    litresDropped: optionalDouble(json, 'litres_dropped'),
    readingValid: optionalBool(json, 'reading_valid'),
  );

  final String kind;
  final String? day;
  final String? check;
  final String? severity;
  final String? status;
  final double? litresDropped;
  final bool? readingValid;
}

final class SafetyRecord extends AreaRecord {
  const SafetyRecord({
    required super.id,
    required this.kind,
    required this.day,
    required this.time,
    required this.type,
    required this.maxSpeedKmh,
    required this.penaltyPoints,
    required this.actionTaken,
    required this.actionStatus,
    required this.incidentStatus,
    required this.incidentSeverity,
  });

  factory SafetyRecord._read(Map<String, dynamic> json) => SafetyRecord(
    id: requireString(json, 'id'),
    kind: requireString(json, 'kind'),
    day: optionalString(json, 'day'),
    time: optionalString(json, 'time'),
    type: optionalString(json, 'type'),
    maxSpeedKmh: optionalDouble(json, 'max_speed_kmh'),
    penaltyPoints: optionalInt(json, 'penalty_points'),
    actionTaken: optionalString(json, 'action_taken'),
    actionStatus: optionalString(json, 'action_status'),
    incidentStatus: optionalString(json, 'incident_status'),
    incidentSeverity: optionalString(json, 'incident_severity'),
  );

  final String kind;
  final String? day;
  final String? time;
  final String? type;
  final double? maxSpeedKmh;
  final int? penaltyPoints;
  final String? actionTaken;
  final String? actionStatus;
  final String? incidentStatus;
  final String? incidentSeverity;
}

final class DrivingRecord extends AreaRecord {
  const DrivingRecord({
    required super.id,
    required this.day,
    required this.km,
    required this.hours,
    required this.trips,
    required this.clockedIn,
  });

  factory DrivingRecord._read(Map<String, dynamic> json) => DrivingRecord(
    id: requireString(json, 'id'),
    day: requireString(json, 'day'),
    km: requireDouble(json, 'km'),
    hours: requireDouble(json, 'hours'),
    trips: requireInt(json, 'trips'),
    clockedIn: requireBool(json, 'clocked_in'),
  );

  final String day;
  final double km;
  final double hours;
  final int trips;
  final bool clockedIn;
}

final class AttendanceRecord extends AreaRecord {
  const AttendanceRecord({
    required super.id,
    required this.day,
    required this.clockIn,
    required this.clockOut,
    required this.hours,
  });

  factory AttendanceRecord._read(Map<String, dynamic> json) => AttendanceRecord(
    id: requireString(json, 'id'),
    day: optionalString(json, 'day'),
    clockIn: optionalString(json, 'clock_in'),
    clockOut: optionalString(json, 'clock_out'),
    hours: optionalDouble(json, 'hours'),
  );

  final String? day;
  final String? clockIn;
  final String? clockOut;
  final double? hours;
}

final class AllowanceRecord extends AreaRecord {
  const AllowanceRecord({
    required super.id,
    required this.day,
    required this.vehicle,
    required this.vehicleClass,
    required this.km,
    required this.distanceNeededKm,
    required this.qualifies,
    required this.earnedUgx,
  });

  factory AllowanceRecord._read(Map<String, dynamic> json) => AllowanceRecord(
    id: requireString(json, 'id'),
    day: requireString(json, 'day'),
    vehicle: requireString(json, 'vehicle'),
    vehicleClass: optionalString(json, 'vehicle_class'),
    km: requireDouble(json, 'km'),
    distanceNeededKm: optionalDouble(json, 'distance_needed_km'),
    qualifies: optionalBool(json, 'qualifies'),
    earnedUgx: optionalInt(json, 'earned_ugx'),
  );

  final String day;
  final String vehicle;
  final String? vehicleClass;
  final double km;
  final double? distanceNeededKm;
  final bool? qualifies;
  final int? earnedUgx;
}
