part of 'calculator_household_bloc.dart';

sealed class CalculatorHouseholdEvent {}

final class CalculatorHouseholdRequested extends CalculatorHouseholdEvent {
  CalculatorHouseholdRequested(this.programmeId, {this.draft});
  final String programmeId;
  final CalculatorHouseholdDraft? draft;
}

final class CalculatorHouseholdCountChanged extends CalculatorHouseholdEvent {
  CalculatorHouseholdCountChanged(this.member, this.delta);
  final CalculatorFamilyMember member;
  final int delta;
}

final class CalculatorHouseholdMemberEdited extends CalculatorHouseholdEvent {
  CalculatorHouseholdMemberEdited(this.group, this.index, this.member);
  final CalculatorFamilyMember group;
  final int index;
  final RelativeDetails member;
}
