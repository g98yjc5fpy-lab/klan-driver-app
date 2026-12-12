import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/data/session_manager.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/home/presentation/home_shell.dart';
import '../features/performance/presentation/performance_providers.dart';
import 'dependencies.dart';
import 'shell_state.dart';
import 'theme/app_theme.dart';
import 'theme/brand_palette.dart';
import 'theme/display_settings.dart';

class KlanDriverApp extends ConsumerWidget {
  const KlanDriverApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(displaySettingsProvider);
    final size = settings.textSize;
    final ThemeData light;
    final ThemeData dark;
    final ThemeMode mode;
    if (settings.highContrast) {
      light = dark = buildTheme(BrandPalette.highContrast, size);
      mode = ThemeMode.dark;
    } else {
      light = buildTheme(BrandPalette.light, size);
      dark = buildTheme(BrandPalette.dark, size);
      mode = switch (settings.theme) {
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
        ThemeChoice.auto => ThemeMode.system,
      };
    }
    return MaterialApp(
      title: 'Klan Driver',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: mode,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final system = media.textScaler.scale(1);
        final scale = (system * size.factor).clamp(0.85, 2.0);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(scale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SessionGate(),
    );
  }
}

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(sessionStatusProvider);
    ref.listen(sessionStatusProvider, (previous, next) {
      if (next == SessionStatus.signedOut) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _forgetScreens(ref),
        );
      } else if (previous == SessionStatus.signedOut) {
        _forgetScreens(ref);
      }
    });
    return switch (status) {
      SessionStatus.signedOut => const SignInScreen(),
      SessionStatus.active || SessionStatus.ended => const HomeShell(),
    };
  }
}

void _forgetScreens(WidgetRef ref) {
  ref.invalidate(performanceProvider);
  ref.invalidate(driverProvider);
  ref.invalidate(shellTabProvider);
  ref.invalidate(recordsAreaProvider);
}
