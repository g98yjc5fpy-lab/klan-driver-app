import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void installErrorBoundary() {
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
  };
  ErrorWidget.builder = (details) => const _FriendlyFault();
}

void reportUncaught(Object error, StackTrace stack) {
  if (kDebugMode) debugPrint('Uncaught: ${error.runtimeType}');
}

class _FriendlyFault extends StatelessWidget {
  const _FriendlyFault();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Something unexpected happened. Please go back and try again.',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
