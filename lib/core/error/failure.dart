sealed class Failure implements Exception {
  const Failure();
}

final class NoConnection extends Failure {
  const NoConnection();
}

final class RequestTimedOut extends Failure {
  const RequestTimedOut();
}

final class SecureConnectionFailed extends Failure {
  const SecureConnectionFailed();
}

final class ServiceUnavailable extends Failure {
  const ServiceUnavailable();
}

final class RateLimited extends Failure {
  const RateLimited(this.retryAfter);

  final Duration retryAfter;
}

final class InvalidCredentials extends Failure {
  const InvalidCredentials();
}

final class AccessTokenRejected extends Failure {
  const AccessTokenRejected();
}

final class SessionEnded extends Failure {
  const SessionEnded();
}

final class AccountForbidden extends Failure {
  const AccountForbidden();
}

final class BadRequest extends Failure {
  const BadRequest([this.serverMessage]);

  final String? serverMessage;
}

final class NotFound extends Failure {
  const NotFound();
}

final class UnreadableResponse extends Failure {
  const UnreadableResponse();
}

final class Unexpected extends Failure {
  const Unexpected();
}
