import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

class GuideStep {
  const GuideStep({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

const guideSteps = [
  GuideStep(
    icon: Icons.speed,
    title: 'Your overall score',
    body: 'The big card on Home shows how you are doing against your target.',
  ),
  GuideStep(
    icon: Icons.grid_view_rounded,
    title: 'Your areas',
    body:
        'Tap an area to see each measure and how close you are to its target.',
  ),
  GuideStep(
    icon: Icons.list,
    title: 'Your records',
    body: 'Records lists every delivery, trip and event behind your numbers.',
  ),
  GuideStep(
    icon: Icons.tune,
    title: 'Make it easy to read',
    body: 'In Settings you can make the text bigger and the colours clearer.',
  ),
];

Future<void> showGuide(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  isDismissible: true,
  builder: (_) => const GuideSheet(),
);

class GuideSheet extends StatefulWidget {
  const GuideSheet({super.key});

  @override
  State<GuideSheet> createState() => _GuideSheetState();
}

class _GuideSheetState extends State<GuideSheet> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final step = guideSteps[_index];
    final last = _index == guideSteps.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                'Step ${_index + 1} of ${guideSteps.length}',
                style: textTheme.bodyMedium?.copyWith(color: palette.muted),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: palette.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  step.icon,
                  size: 44,
                  color: palette.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                step.title,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              step.body,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                if (last) {
                  Navigator.of(context).pop();
                } else {
                  setState(() => _index++);
                }
              },
              child: Text(last ? 'Got it' : 'Next'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: last
                  ? () => setState(() => _index = 0)
                  : () => Navigator.of(context).pop(),
              child: Text(last ? 'Start again' : 'Skip'),
            ),
          ],
        ),
      ),
    );
  }
}
