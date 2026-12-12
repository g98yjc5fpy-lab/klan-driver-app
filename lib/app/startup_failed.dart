import 'package:flutter/material.dart';

import '../core/error/failure.dart';
import '../core/error/failure_message.dart';
import '../core/widgets/error_view.dart';
import 'theme/app_theme.dart';
import 'theme/brand_palette.dart';
import 'theme/display_settings.dart';

class StartupFailedApp extends StatelessWidget {
  const StartupFailedApp({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Klan Driver',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(BrandPalette.light, TextSize.normal),
      home: Scaffold(
        body: ErrorView(
          message: describeFailure(const Unexpected()),
          onAction: onRetry,
        ),
      ),
    );
  }
}
