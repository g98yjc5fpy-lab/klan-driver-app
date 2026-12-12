import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/failure_message.dart';
import '../../../core/widgets/inline_alert.dart';
import '../../performance/presentation/performance_providers.dart';
import 'session_notice.dart';

Future<void> showWelcomeBack(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const WelcomeBackSheet(),
    );

class WelcomeBackSheet extends ConsumerStatefulWidget {
  const WelcomeBackSheet({super.key});

  @override
  ConsumerState<WelcomeBackSheet> createState() => _WelcomeBackSheetState();
}

class _WelcomeBackSheetState extends ConsumerState<WelcomeBackSheet> {
  final _password = TextEditingController();
  String? _username;
  bool _show = false;
  bool _busy = false;
  FailureMessage? _problem;

  @override
  void initState() {
    super.initState();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final saved = await ref.read(dependenciesProvider).auth.savedUsername();
    if (mounted) setState(() => _username = saved);
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _username;
    if (_busy || username == null) return;
    if (_password.text.isEmpty) {
      setState(() {
        _problem = const FailureMessage(
          title: 'Almost there',
          body: 'Enter your password.',
          screen: ErrorScreen.cantLoad,
          snackbar: '',
          action: RecoveryAction.tryAgain,
        );
      });
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(dependenciesProvider)
          .auth
          .signIn(username, _password.text);
      if (!mounted) return;
      await ref.read(performanceProvider.notifier).refresh();
      await ref.read(driverProvider.notifier).refresh();
      if (!mounted) return;
      ref.invalidate(sessionEndingSoonProvider);
      Navigator.of(context).pop();
    } on Failure catch (failure) {
      _fail(failure);
    } on Object {
      _fail(const Unexpected());
    }
  }

  void _fail(Failure failure) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = describeSignInFailure(failure, welcomeBack: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final driver = ref.watch(driverProvider).value;
    final first = (driver?.hasName ?? false) ? driver!.firstName : null;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                first == null ? 'Welcome back' : 'Welcome back, $first',
                style: textTheme.headlineLarge?.copyWith(fontSize: 28),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sign in to update your data. Your numbers stay here until then.',
              style: textTheme.bodyLarge?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.person_outline, color: palette.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_username ?? '', style: textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _password,
              enabled: !_busy,
              autofocus: true,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              style: textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Your password',
                suffixIcon: IconButton(
                  tooltip: _show ? 'Hide password' : 'Show password',
                  constraints: BoxConstraints.tightFor(
                    width: context.metrics.minTarget,
                    height: context.metrics.minTarget,
                  ),
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(
                    _show
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            if (_problem != null) ...[
              const SizedBox(height: 14),
              InlineAlert(title: _problem!.title, body: _problem!.body),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Updating…' : 'Update my data'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    );
  }
}
