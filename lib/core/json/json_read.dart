import '../error/failure.dart';

Map<String, dynamic> asObject(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  throw const UnreadableResponse();
}

List<dynamic> asList(Object? raw) {
  if (raw is List<dynamic>) return raw;
  throw const UnreadableResponse();
}

String requireString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw const UnreadableResponse();
}

String? optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) return value;
  throw const UnreadableResponse();
}

bool requireBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) return value;
  throw const UnreadableResponse();
}

bool? optionalBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is bool) return value;
  throw const UnreadableResponse();
}

int requireInt(Map<String, dynamic> json, String key) {
  final value = optionalInt(json, key);
  if (value == null) throw const UnreadableResponse();
  return value;
}

int? optionalInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is double && value.isFinite && value == value.roundToDouble()) {
    return value.toInt();
  }
  throw const UnreadableResponse();
}

double requireDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw const UnreadableResponse();
}

double? optionalDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is num) return value.toDouble();
  throw const UnreadableResponse();
}

DateTime requireDateTime(Map<String, dynamic> json, String key) {
  final parsed = DateTime.tryParse(requireString(json, key));
  if (parsed == null) throw const UnreadableResponse();
  return parsed;
}

DateTime? optionalDateTime(Map<String, dynamic> json, String key) {
  final text = optionalString(json, key);
  if (text == null) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) throw const UnreadableResponse();
  return parsed;
}
