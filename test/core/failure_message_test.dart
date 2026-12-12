import 'package:flutter_test/flutter_test.dart';
import 'package:klan_driver/core/error/failure.dart';
import 'package:klan_driver/core/error/failure_message.dart';

const List<Failure> _every = [
  NoConnection(),
  RequestTimedOut(),
  SecureConnectionFailed(),
  ServiceUnavailable(),
  RateLimited(Duration(seconds: 30)),
  InvalidCredentials(),
  AccessTokenRejected(),
  SessionEnded(),
  AccountForbidden(),
  BadRequest('Safe to show.'),
  NotFound(),
  UnreadableResponse(),
  Unexpected(),
];

const List<String> _technicalWords = [
  'token',
  'session',
  'expired',
  'unauthorized',
  'unauthorised',
  '401',
  '403',
  '404',
  '429',
  '503',
  'error',
  'exception',
  'refresh',
  'null',
  'http',
  'server',
  'api',
];

void main() {
  test('every failure has a plain title, body and snackbar', () {
    for (final failure in _every) {
      for (final signedIn in [true, false]) {
        for (final saved in [true, false]) {
          final message = describeFailure(
            failure,
            FailureContext(hasSavedData: saved, signedIn: signedIn),
          );
          final text = '${message.title} ${message.body} ${message.snackbar}'
              .toLowerCase();
          expect(message.title, isNotEmpty);
          expect(message.body, isNotEmpty);
          expect(message.snackbar, isNotEmpty);
          for (final word in _technicalWords) {
            expect(
              RegExp('\\b$word\\b').hasMatch(text),
              isFalse,
              reason: '${failure.runtimeType} mentions "$word": $text',
            );
          }
        }
      }
    }
  });

  test('connection problems offer to try again and keep retrying', () {
    for (final failure in const [
      NoConnection(),
      RequestTimedOut(),
      ServiceUnavailable(),
    ]) {
      final message = describeFailure(failure);
      expect(message.screen, ErrorScreen.cantLoad);
      expect(message.action, RecoveryAction.tryAgain);
      expect(message.keepsRetrying, isTrue);
    }
  });

  test('rate limiting tells the driver how long to wait', () {
    final message = describeFailure(const RateLimited(Duration(seconds: 30)));
    expect(message.waitSeconds, 30);
    expect(message.body, contains('30 seconds'));
  });

  test(
    'no data at sign-in leads back to sign-in, signed in offers a retry',
    () {
      final atSignIn = describeFailure(
        const AccountForbidden(),
        const FailureContext(signedIn: false),
      );
      expect(atSignIn.screen, ErrorScreen.noAccess);
      expect(atSignIn.action, RecoveryAction.backToSignIn);
      final signedIn = describeFailure(const AccountForbidden());
      expect(signedIn.action, RecoveryAction.tryAgain);
      expect(signedIn.title, isNot(atSignIn.title));
    },
  );

  test(
    'the unexpected message mentions saved numbers only when they exist',
    () {
      final withSaved = describeFailure(
        const Unexpected(),
        const FailureContext(hasSavedData: true),
      );
      final without = describeFailure(const Unexpected());
      expect(withSaved.body, contains('saved numbers'));
      expect(without.body, isNot(contains('saved numbers')));
    },
  );

  test('an ended session asks to sign in without alarming words', () {
    final message = describeFailure(const SessionEnded());
    expect(message.action, RecoveryAction.signIn);
    expect(message.body, contains('saved numbers'));
  });

  test('a wrong password says so in plain words', () {
    final message = describeFailure(const InvalidCredentials());
    expect(message.title, contains('password'));
  });
}
