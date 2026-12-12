import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/dependencies.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/brand_palette.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/failure_message.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/inline_alert.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _showPassword = false;
  bool _submitting = false;
  bool _noData = false;
  bool _credentialsWrong = false;
  FailureMessage? _problem;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() {
        _credentialsWrong = true;
        _problem = const FailureMessage(
          title: 'Almost there',
          body: 'Enter your username and your password.',
          screen: ErrorScreen.cantLoad,
          snackbar: '',
          action: RecoveryAction.tryAgain,
        );
      });
      return;
    }
    setState(() {
      _submitting = true;
      _problem = null;
      _credentialsWrong = false;
    });
    final auth = ref.read(dependenciesProvider).auth;
    try {
      await auth.signIn(_username.text, _password.text);
    } on Failure catch (failure) {
      _handle(failure);
    } on Object {
      _handle(const Unexpected());
    }
  }

  void _handle(Failure failure) {
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (failure is AccountForbidden) {
        _noData = true;
        return;
      }
      _problem = describeSignInFailure(failure, welcomeBack: false);
      _credentialsWrong = failure is InvalidCredentials;
    });
  }

  void _backToForm() {
    setState(() {
      _noData = false;
      _password.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_noData) {
      return Scaffold(
        body: ErrorView(
          message: describeFailure(
            const AccountForbidden(),
            const FailureContext(signedIn: false),
          ),
          onAction: _backToForm,
        ),
      );
    }
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final problem = _problem;
    final hasProblem = problem != null && _credentialsWrong;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: context.metrics.pagePadding + 4,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 48),
                    Semantics(
                      label: 'Klan Logistics',
                      image: true,
                      child: ExcludeSemantics(
                        child: Image.asset(
                          'assets/brand/klan_logo_source.png',
                          width: 190,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Semantics(
                      header: true,
                      child: Text('Sign in', style: textTheme.headlineLarge),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "See how you're doing against your targets.",
                      style: textTheme.bodyLarge?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 24),
                    _label(textTheme, 'Username'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _username,
                      enabled: !_submitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.username],
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                      style: textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: 'Your username',
                        errorText: null,
                        enabledBorder: hasProblem
                            ? _errorBorder(palette)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _label(textTheme, 'Password'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _password,
                      focusNode: _passwordFocus,
                      enabled: !_submitting,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      style: textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: 'Your password',
                        enabledBorder: hasProblem
                            ? _errorBorder(palette)
                            : null,
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? 'Hide password'
                              : 'Show password',
                          constraints: BoxConstraints.tightFor(
                            width: context.metrics.minTarget,
                            height: context.metrics.minTarget,
                          ),
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                    if (problem != null) ...[
                      const SizedBox(height: 18),
                      InlineAlert(title: problem.title, body: problem.body),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const Text('Signing in…')
                            : const Text('Sign in'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.wifi_off_outlined,
                          size: 22,
                          color: palette.muted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'You need a signal to sign in and to update your '
                            'numbers. Your last numbers stay on this phone, '
                            'so you can still see them without one.',
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(TextTheme textTheme, String text) =>
      Text(text, style: textTheme.titleMedium);

  OutlineInputBorder _errorBorder(BrandPalette palette) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: palette.bad, width: palette.borderWidth + 1),
  );
}
