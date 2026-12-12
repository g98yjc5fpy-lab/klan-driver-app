import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _load(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

String _flutterRoot() {
  final fromEnvironment = Platform.environment['FLUTTER_ROOT'];
  if (fromEnvironment != null) return fromEnvironment;
  var directory = File(Platform.resolvedExecutable).parent;
  while (directory.parent.path != directory.path) {
    final fonts = Directory(
      '${directory.path}/bin/cache/artifacts/material_fonts',
    );
    if (fonts.existsSync()) return directory.path;
    directory = directory.parent;
  }
  return 'C:/flutter';
}

File? _materialIcons() {
  final fonts = Directory(
    '${_flutterRoot()}/bin/cache/artifacts/material_fonts',
  );
  if (!fonts.existsSync()) return null;
  for (final entity in fonts.listSync()) {
    if (entity is File &&
        entity.path.toLowerCase().endsWith('materialicons-regular.otf')) {
      return entity;
    }
  }
  return null;
}

Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _load('Onest', 'assets/fonts/Onest.ttf');
  final icons = _materialIcons();
  if (icons != null) await _load('MaterialIcons', icons.path);
}
