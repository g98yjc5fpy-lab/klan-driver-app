import 'failure.dart';

enum ErrorScreen { cantLoad, noAccess, unexpected }

enum RecoveryAction {
  tryAgain('Try again'),
  signIn('Sign in'),
  backToSignIn('Back to sign in'),
  signOut('Sign out'),
  none('');

  const RecoveryAction(this.label);

  final String label;
}

class FailureMessage {
  const FailureMessage({
    required this.title,
    required this.body,
    required this.screen,
    required this.snackbar,
    required this.action,
    this.waitSeconds,
    this.keepsRetrying = false,
  });

  final String title;
  final String body;
  final ErrorScreen screen;
  final String snackbar;
  final RecoveryAction action;
  final int? waitSeconds;
  final bool keepsRetrying;
}

class FailureContext {
  const FailureContext({this.hasSavedData = false, this.signedIn = true});

  final bool hasSavedData;
  final bool signedIn;
}

String waitText(int seconds) {
  if (seconds < 90) return seconds == 1 ? '1 second' : '$seconds seconds';
  final minutes = (seconds / 60).ceil();
  if (minutes < 90) return '$minutes minutes';
  return 'a while';
}

const String _savedNote = 'Your saved numbers are still on this phone.';

FailureMessage describeFailure(
  Failure failure, [
  FailureContext context = const FailureContext(),
]) {
  const keepStale = "Couldn't update. Showing your saved numbers.";
  switch (failure) {
    case NoConnection():
      return const FailureMessage(
        title: "Can't load your numbers",
        body:
            'Check your signal or try again in a minute. Your numbers '
            "will appear as soon as we're back.",
        screen: ErrorScreen.cantLoad,
        snackbar: keepStale,
        action: RecoveryAction.tryAgain,
        keepsRetrying: true,
      );
    case RequestTimedOut():
      return const FailureMessage(
        title: 'Taking longer than usual',
        body: 'Your signal is slow. Try again in a moment.',
        screen: ErrorScreen.cantLoad,
        snackbar: keepStale,
        action: RecoveryAction.tryAgain,
        keepsRetrying: true,
      );
    case SecureConnectionFailed():
      return const FailureMessage(
        title: "Can't connect safely",
        body:
            "Check that your phone's date and time are right, "
            'then try again.',
        screen: ErrorScreen.cantLoad,
        snackbar: keepStale,
        action: RecoveryAction.tryAgain,
      );
    case ServiceUnavailable():
      return const FailureMessage(
        title: "Can't load your numbers",
        body:
            "Klan isn't answering right now. This is on our side. "
            'Try again in a minute.',
        screen: ErrorScreen.cantLoad,
        snackbar: keepStale,
        action: RecoveryAction.tryAgain,
        keepsRetrying: true,
      );
    case RateLimited(:final retryAfter):
      final seconds = retryAfter.inSeconds < 1 ? 1 : retryAfter.inSeconds;
      return FailureMessage(
        title: "Let's pause for a moment",
        body:
            "You've asked for a lot at once. We'll try again in "
            '${waitText(seconds)}.',
        screen: ErrorScreen.cantLoad,
        snackbar: keepStale,
        action: RecoveryAction.tryAgain,
        waitSeconds: seconds,
        keepsRetrying: true,
      );
    case InvalidCredentials():
      return const FailureMessage(
        title: "That username or password isn't right",
        body: 'Check them and try again.',
        screen: ErrorScreen.cantLoad,
        snackbar: "That username or password isn't right.",
        action: RecoveryAction.tryAgain,
      );
    case SessionEnded() || AccessTokenRejected():
      return const FailureMessage(
        title: 'Sign in to update your numbers',
        body:
            'Your saved numbers are still here. Sign in to bring them '
            'up to date.',
        screen: ErrorScreen.cantLoad,
        snackbar: 'Sign in to update your numbers.',
        action: RecoveryAction.signIn,
      );
    case AccountForbidden():
      return context.signedIn
          ? const FailureMessage(
              title: "Your account isn't available right now",
              body:
                  "You're signed in, but Klan isn't showing numbers for "
                  'this account at the moment. Please ask your supervisor '
                  'to check it.',
              screen: ErrorScreen.noAccess,
              snackbar: "Your account isn't available right now.",
              action: RecoveryAction.tryAgain,
            )
          : const FailureMessage(
              title: 'No data for your account yet',
              body:
                  'Your username and password are right, but there are '
                  'no numbers for this account yet. Please ask your '
                  'supervisor.',
              screen: ErrorScreen.noAccess,
              snackbar: 'No data for your account yet.',
              action: RecoveryAction.backToSignIn,
            );
    case BadRequest() || NotFound() || UnreadableResponse() || Unexpected():
      return FailureMessage(
        title: 'Something unexpected happened',
        body:
            'Something went wrong on our side. Please try again.'
            '${context.hasSavedData ? ' $_savedNote' : ''}',
        screen: ErrorScreen.unexpected,
        snackbar: context.hasSavedData
            ? keepStale
            : 'Something went wrong. Please try again.',
        action: RecoveryAction.tryAgain,
      );
  }
}

FailureMessage describeSignInFailure(
  Failure failure, {
  required bool welcomeBack,
}) {
  const action = RecoveryAction.tryAgain;
  final goal = welcomeBack ? 'update your data' : 'sign in';
  switch (failure) {
    case InvalidCredentials() || AccessTokenRejected() || SessionEnded():
      return FailureMessage(
        title: "That didn't work",
        body: welcomeBack
            ? "Your password isn't right. Check it and try again."
            : "Your username or password isn't right. "
                  'Check them and try again.',
        screen: ErrorScreen.cantLoad,
        snackbar: '',
        action: action,
      );
    case NoConnection() || RequestTimedOut():
      return FailureMessage(
        title: 'No signal',
        body: 'Connect to the internet to $goal.',
        screen: ErrorScreen.cantLoad,
        snackbar: '',
        action: action,
      );
    case ServiceUnavailable():
      return FailureMessage(
        title: "Can't $goal right now",
        body: "Klan isn't answering right now. Try again in a minute.",
        screen: ErrorScreen.cantLoad,
        snackbar: '',
        action: action,
      );
    case RateLimited(:final retryAfter):
      final seconds = retryAfter.inSeconds < 1 ? 1 : retryAfter.inSeconds;
      return FailureMessage(
        title: 'Too many tries',
        body: 'Please wait ${waitText(seconds)}, then try again.',
        screen: ErrorScreen.cantLoad,
        snackbar: '',
        action: action,
        waitSeconds: seconds,
      );
    default:
      return describeFailure(failure, const FailureContext(signedIn: false));
  }
}
