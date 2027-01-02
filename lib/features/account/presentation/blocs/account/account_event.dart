part of 'account_bloc.dart';

sealed class AccountEvent {}

final class AccountRequested extends AccountEvent {}

final class AccountPreferencesChanged extends AccountEvent {
  AccountPreferencesChanged({this.biometricSignIn, this.notifications});
  final bool? biometricSignIn;
  final bool? notifications;
}
