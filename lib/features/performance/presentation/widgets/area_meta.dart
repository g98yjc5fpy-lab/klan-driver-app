import 'package:flutter/material.dart';

import '../../domain/area.dart';

class AreaMeta {
  const AreaMeta({required this.title, required this.icon});

  final String title;
  final IconData icon;
}

AreaMeta areaMeta(Area area) => switch (area) {
  Area.deliveries => const AreaMeta(
    title: 'Deliveries',
    icon: Icons.local_shipping_outlined,
  ),
  Area.completion => const AreaMeta(
    title: 'Completion',
    icon: Icons.task_alt_outlined,
  ),
  Area.fuel => const AreaMeta(
    title: 'Fuel',
    icon: Icons.local_gas_station_outlined,
  ),
  Area.safety => const AreaMeta(title: 'Safety', icon: Icons.shield_outlined),
  Area.driving => const AreaMeta(title: 'Driving', icon: Icons.speed),
  Area.attendance => const AreaMeta(title: 'Attendance', icon: Icons.schedule),
  Area.allowance => const AreaMeta(
    title: 'Allowance',
    icon: Icons.payments_outlined,
  ),
};
