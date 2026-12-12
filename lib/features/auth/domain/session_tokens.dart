import '../../../core/error/failure.dart';
import '../../../core/network/api_response.dart';

class SessionTokens {
  const SessionTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.sessionEndsAt,
  });

  factory SessionTokens.fromResponse(ApiResponse response, DateTime now) {
    final json = response.jsonObject();
    final access = json['access_token'];
    final refresh = json['refresh_token'];
    final accessSeconds = json['expires_in'];
    final sessionSeconds = json['refresh_expires_in'];
    if (access is! String ||
        refresh is! String ||
        accessSeconds is! int ||
        sessionSeconds is! int) {
      throw const UnreadableResponse();
    }
    return SessionTokens(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: now.add(Duration(seconds: accessSeconds)),
      sessionEndsAt: now.add(Duration(seconds: sessionSeconds)),
    );
  }

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime sessionEndsAt;

  bool accessNeedsRefresh(DateTime now, Duration margin) =>
      !now.add(margin).isBefore(accessExpiresAt);

  bool sessionIsOver(DateTime now) => !now.isBefore(sessionEndsAt);
}
