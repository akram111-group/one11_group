part of 'auth_bloc.dart';

sealed class AuthEvent {
  AuthEvent(this.revision);
  final int revision;
}

final class AuthRestoreRequested extends AuthEvent {
  AuthRestoreRequested(super.revision);
  final result = Completer<void>();
}

final class AuthSignInRequested extends AuthEvent {
  AuthSignInRequested(super.revision, this.tokens);
  final SessionTokens tokens;
  final result = Completer<bool>();
}

final class AuthSignOutRequested extends AuthEvent {
  AuthSignOutRequested(super.revision);
  final result = Completer<void>();
}

final class AuthSessionLocked extends AuthEvent {
  AuthSessionLocked(super.revision);
  final result = Completer<void>();
}

final class AuthExpiryRequested extends AuthEvent {
  AuthExpiryRequested(super.revision, this.accessToken);
  final String accessToken;
  final result = Completer<void>();
}
