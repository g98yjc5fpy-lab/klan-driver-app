class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    this.requestTimeout = const Duration(seconds: 15),
  });

  static final production = ApiConfig(
    baseUrl: Uri.parse('https://cms.klanlogistics.com:8443/test/v1'),
  );

  final Uri baseUrl;
  final Duration requestTimeout;

  Uri resolve(String path, [Map<String, String>? query]) {
    final base = baseUrl.path.endsWith('/')
        ? baseUrl.path.substring(0, baseUrl.path.length - 1)
        : baseUrl.path;
    final tail = path.startsWith('/') ? path : '/$path';
    return baseUrl.replace(
      path: '$base$tail',
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }
}
