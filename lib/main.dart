import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'app/error_boundary.dart';
import 'app/startup_failed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorBoundary();
  await runZonedGuarded(start, reportUncaught);
}

Future<void> start() async {
  try {
    final dependencies = await AppDependencies.production();
    runApp(
      ProviderScope(
        overrides: [dependenciesProvider.overrideWithValue(dependencies)],
        child: const KlanDriverApp(),
      ),
    );
  } on Object {
    runApp(const StartupFailedApp(onRetry: start));
  }
}
