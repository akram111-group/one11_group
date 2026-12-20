import '../../../../core/data/models/session_tokens.dart';

/// Business outcomes, independent of any guessed endpoint or JSON response.
sealed class RegistrationResult {
  const RegistrationResult();
}

/// POST /api/register creates an account without issuing a token or sending OTP.
final class RegistrationCreated extends RegistrationResult {
  const RegistrationCreated();
}

/// A successful backend response requests verification. It is not a session.
final class RegistrationVerificationRequired extends RegistrationResult {
  const RegistrationVerificationRequired({this.reference});

  /// Optional opaque value supplied by the real backend, never generated here.
  final String? reference;
}

/// Supports a provider that returns an already-verified account (e.g. UAE PASS).
final class RegistrationAuthenticated extends RegistrationResult {
  const RegistrationAuthenticated(this.tokens);
  final SessionTokens tokens;
}
