import 'package:freezed_annotation/freezed_annotation.dart';
part 'session_tokens.freezed.dart';
part 'session_tokens.g.dart';

/// Map the actual login response to this shared storage model in the auth feature.
@freezed
abstract class SessionTokens with _$SessionTokens {
  const SessionTokens._();
  const factory SessionTokens({
    required String accessToken,
    String? refreshToken,
    DateTime? accessExpiresAt,
  }) = _SessionTokens;
  bool get isExpired =>
      accessExpiresAt != null && !DateTime.now().isBefore(accessExpiresAt!);
  factory SessionTokens.fromJson(Map<String, dynamic> json) =>
      _$SessionTokensFromJson(json);
}
