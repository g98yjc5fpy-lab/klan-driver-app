import '../../../core/error/failure.dart';

enum Area {
  deliveries('deliveries'),
  completion('completion'),
  fuel('fuel'),
  safety('safety'),
  driving('driving'),
  attendance('attendance'),
  allowance('allowance');

  const Area(this.apiName);

  final String apiName;

  static Area? tryParse(Object? raw) {
    for (final area in values) {
      if (area.apiName == raw) return area;
    }
    return null;
  }

  static Area parse(Object? raw) {
    final found = tryParse(raw);
    if (found == null) throw const UnreadableResponse();
    return found;
  }
}
