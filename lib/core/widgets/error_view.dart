import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../error/failure_message.dart';
import 'truck_scene.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({
    required this.message,
    required this.onAction,
    this.footnote,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  final FailureMessage message;
  final VoidCallback? onAction;
  final String? footnote;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final actionLabel = message.action.label;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.metrics.pagePadding),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 280),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 24),
                      TruckScene(screen: message.screen),
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(
                          message.title,
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        message.body,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
            if (actionLabel.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
              ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onSecondary,
                  child: Text(secondaryLabel!),
                ),
              ),
            ],
            if (footnote != null) ...[
              const SizedBox(height: 12),
              Text(
                footnote!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
