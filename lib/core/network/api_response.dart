import 'dart:convert';

import '../error/failure.dart';

class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    required this.headers,
    required this.body,
  });

  final int statusCode;
  final Map<String, String> headers;
  final String body;

  bool get notModified => statusCode == 304;

  String? get etag => headers['etag'];

  String? get lastModified => headers['last-modified'];

  Map<String, dynamic> jsonObject() {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      throw const UnreadableResponse();
    }
    throw const UnreadableResponse();
  }
}
