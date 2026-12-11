const Duration kampalaOffset = Duration(hours: 3);

const List<String> _weekdays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

DateTime toKampala(DateTime moment) => moment.toUtc().add(kampalaOffset);

String _two(int value) => value.toString().padLeft(2, '0');

String clockText(DateTime kampala) =>
    '${_two(kampala.hour)}:${_two(kampala.minute)}';

String shortDate(DateTime kampala) =>
    '${kampala.day} ${_months[kampala.month - 1]}';

String weekdayDate(DateTime kampala) =>
    '${_weekdays[kampala.weekday - 1]} ${shortDate(kampala)}';

DateTime? parseDay(String? day) {
  if (day == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
  if (match == null) return null;
  return DateTime.utc(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

String fullDate(DateTime kampala) => '${weekdayDate(kampala)} ${kampala.year}';

String dayText(String? day) {
  final parsed = parseDay(day);
  return parsed == null ? 'Date unknown' : fullDate(parsed);
}

String dayRangeText(String from, String to) {
  final start = parseDay(from);
  final end = parseDay(to);
  if (start == null || end == null) return 'This period';
  if (start.year == end.year) {
    return '${shortDate(start)} – ${shortDate(end)} ${end.year}';
  }
  return '${shortDate(start)} ${start.year} – ${shortDate(end)} ${end.year}';
}

String isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${_two(day.month)}-${_two(day.day)}';

String momentText(DateTime moment) {
  final local = toKampala(moment);
  return '${fullDate(local)} · ${clockText(local)}';
}

String updatedText(DateTime fetchedAt, DateTime now) {
  final then = toKampala(fetchedAt);
  final today = toKampala(now);
  final sameDay =
      then.year == today.year &&
      then.month == today.month &&
      then.day == today.day;
  if (sameDay) return 'today ${clockText(then)}';
  final age = today.difference(then);
  if (age < const Duration(days: 6)) {
    return '${_weekdays[then.weekday - 1]} ${clockText(then)}';
  }
  return '${shortDate(then)} ${clockText(then)}';
}
