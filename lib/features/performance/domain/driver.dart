import '../../../core/json/json_read.dart';
import 'area.dart';
import 'performance.dart';

class Driver {
  const Driver({
    required this.displayName,
    required this.vehicle,
    required this.vehicleClass,
    required this.contract,
    required this.period,
    required this.areas,
  });

  factory Driver.fromJson(Map<String, dynamic> root) {
    final data = asObject(root['data']);
    return Driver(
      displayName: optionalString(data, 'display_name') ?? '',
      vehicle: optionalString(data, 'vehicle'),
      vehicleClass: optionalString(data, 'vehicle_class'),
      contract: optionalString(data, 'contract'),
      period: Period.fromJson(data['period']),
      areas: [for (final entry in asList(data['areas'])) ?Area.tryParse(entry)],
    );
  }

  final String displayName;
  final String? vehicle;
  final String? vehicleClass;
  final String? contract;
  final Period period;
  final List<Area> areas;

  bool get hasName => displayName.trim().isNotEmpty;

  String get firstName {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? displayName : parts.first;
  }
}
