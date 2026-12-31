import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/entities/calculator_household.dart';
import '../blocs/calculator_household/calculator_household_bloc.dart';
import '../widgets/calculator_family_counter.dart';
import '../widgets/calculator_nationality_field.dart';
import '../widgets/calculator_scaffold.dart';
import '../widgets/calculator_styles.dart';

@RoutePage()
class CalculatorHouseholdScreen extends StatefulWidget {
  const CalculatorHouseholdScreen({
    required this.applicant,
    required this.nationalities,
    this.initialDraft,
    this.onDraftChanged,
    this.onEstimate,
    super.key,
  });
  final CalculatorApplicantDetails applicant;
  final List<CalculatorNationality> nationalities;
  final CalculatorHouseholdDraft? initialDraft;
  final ValueChanged<CalculatorHouseholdDraft>? onDraftChanged;
  final ValueChanged<CalculatorEstimateRequest>? onEstimate;
  @override
  State<CalculatorHouseholdScreen> createState() =>
      _CalculatorHouseholdScreenState();
}

class _CalculatorHouseholdScreenState extends State<CalculatorHouseholdScreen> {
  bool _openingResult = false;
  Future<void> _estimate(
    BuildContext context,
    CalculatorEstimateRequest request,
  ) async {
    if (widget.onEstimate case final callback?) {
      callback(request);
      return;
    }
    if (_openingResult) return;
    _openingResult = true;
    try {
      await context.router.push(CalculatorResultRoute(request: request));
    } finally {
      _openingResult = false;
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<CalculatorHouseholdBloc>()
      ..add(
        CalculatorHouseholdRequested(
          widget.applicant.programme.id,
          draft: widget.initialDraft,
        ),
      ),
    child: BlocConsumer<CalculatorHouseholdBloc, CalculatorHouseholdState>(
      listener: (context, state) {
        if (state is CalculatorHouseholdSuccessful && state.data != null) {
          widget.onDraftChanged?.call(state.data!.draft);
        }
        if (state is CalculatorHouseholdFailure && state.data != null) {
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        }
      },
      builder: (context, state) {
        final bloc = context.read<CalculatorHouseholdBloc>();
        final data = state.data;
        final busy = state is CalculatorHouseholdLoading;
        return CalculatorScaffold(
          step: 3,
          title: context.l10n.calculator_family_title,
          description: context.l10n.calculator_family_description,
          continueLabel: context.l10n.calculator_estimate,
          continueIcon: Assets.icons.svg.calculator.estimateArrow,
          onBack: () => context.router.maybePop(),
          onContinue:
              data == null ||
                  busy ||
                  (data.options.requiresDetails &&
                      data.draft.members.any((m) => !m.valid))
              ? null
              : () {
                  final request = CalculatorEstimateRequest(
                    applicant: widget.applicant,
                    household: data.draft,
                  );
                  _estimate(context, request);
                },
          body: data == null
              ? state is CalculatorHouseholdFailure
                    ? BaseErrorWidget(
                        failure: state.failure,
                        onRetry: () => bloc.add(
                          CalculatorHouseholdRequested(
                            widget.applicant.programme.id,
                            draft: widget.initialDraft,
                          ),
                        ),
                      )
                    : const Center(child: CircularProgressIndicator.adaptive())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final member in CalculatorFamilyMember.values) ...[
                      if (member != CalculatorFamilyMember.spouse)
                        SizedBox(height: 10.0.hMax),
                      CalculatorFamilyCounter(
                        member: member,
                        count: data.draft.count(member),
                        maximum: data.options.maximumCounts[member] ?? 0,
                        enabled: !busy,
                        onChanged: (delta) => bloc.add(
                          CalculatorHouseholdCountChanged(member, delta),
                        ),
                      ),
                    ],
                    SizedBox(height: 18.0.hMax),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          context.l10n.calculator_family_total(
                            data.draft.total,
                          ),
                          key: const ValueKey('calculator-household-total'),
                          style: CalculatorStyles.text(
                            context,
                            AppTypography.calculatorFamilySummary,
                            color: CalculatorStyles.muted(context),
                          ),
                        ),
                      ),
                    ),
                    if (data.options.requiresDetails)
                      for (final member in CalculatorFamilyMember.values)
                        for (var i = 0; i < data.draft.count(member); i++)
                          _RelativeFields(
                            key: ValueKey((member, i)),
                            index: i,
                            nationalities: widget.nationalities,
                            details:
                                data.draft.details[(member, i)] ??
                                RelativeDetails(member),
                            bloc: bloc,
                          ),
                    if (data.options.requiresDetails &&
                        data.draft.members.any((m) => !m.sameNationality))
                      Padding(
                        padding: EdgeInsets.only(top: 12.0.hMax),
                        child: Text(
                          context.l10n.calculator_nationality_note,
                          style: CalculatorStyles.text(
                            context,
                            AppTypography.calculatorProgrammeDescription,
                            color: context.colors.secondaryText,
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    ),
  );
}

class _RelativeFields extends StatelessWidget {
  const _RelativeFields({
    required super.key,
    required this.index,
    required this.nationalities,
    required this.details,
    required this.bloc,
  });
  final int index;
  final List<CalculatorNationality> nationalities;
  final RelativeDetails details;
  final CalculatorHouseholdBloc bloc;
  @override
  Widget build(BuildContext context) {
    final group = details.group;
    final t = context.l10n;
    final child =
        group == CalculatorFamilyMember.childUnder18 ||
        group == CalculatorFamilyMember.childAdult;
    void edit({
      String? age,
      String? relation,
      bool? sameNationality,
      CalculatorNationality? nationality,
    }) {
      final current = bloc.state.data!.draft.details[(group, index)] ?? details;
      final same = sameNationality ?? current.sameNationality;
      bloc.add(
        CalculatorHouseholdMemberEdited(
          group,
          index,
          RelativeDetails(
            group,
            age: age == null ? current.age : int.tryParse(age),
            childRelation: relation ?? current.childRelation,
            sameNationality: same,
            nationality: same ? null : nationality ?? current.nationality,
          ),
        ),
      );
    }

    final range = switch (group) {
      CalculatorFamilyMember.childUnder18 => '0–17',
      CalculatorFamilyMember.childAdult => '18–30',
      _ => '0–120',
    };
    final label = CalculatorFamilyCounter.memberLabel(context, group);
    final field = InputDecoration(
      filled: true,
      fillColor: context.colors.accountCardSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide.none,
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: 16.0.hMax),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            group == CalculatorFamilyMember.spouse
                ? label
                : '$label · ${index + 1}',
            style: CalculatorStyles.text(
              context,
              AppTypography.calculatorFamilyLabel,
            ),
          ),
          SizedBox(height: 8.0.hMax),
          if (child)
            DropdownButtonFormField<String>(
              initialValue: details.childRelation,
              isExpanded: true,
              decoration: field.copyWith(labelText: t.calc_relation),
              items: [
                DropdownMenuItem(value: 'son', child: Text(t.calc_son)),
                DropdownMenuItem(
                  value: 'daughter',
                  child: Text(t.calc_daughter),
                ),
              ],
              onChanged: (v) => edit(relation: v),
            ),
          if (child) const SizedBox(height: 10),
          TextFormField(
            initialValue: details.age?.toString(),
            keyboardType: TextInputType.number,
            inputFormatters: [
              const LatinDigitsInputFormatter(),
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: field.copyWith(
              labelText: '${t.calc_member_age} ($range)',
              errorText: details.age != null && !details.validAge
                  ? '${t.calc_member_age} $range'
                  : null,
            ),
            onChanged: (v) => edit(age: v),
          ),
          CheckboxListTile(
            key: ValueKey('family-${group.name}-$index-same'),
            value: details.sameNationality,
            onChanged: (value) => edit(sameNationality: value),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: context.colors.gold500,
            checkColor: context.colors.brown950,
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              t.calculator_same_nationality,
              style: CalculatorStyles.text(
                context,
                AppTypography.calculatorFamilySummary,
              ),
            ),
          ),
          if (!details.sameNationality)
            CalculatorNationalityField(
              fieldId: 'family-${group.name}-$index-nationality',
              nationalities: nationalities,
              selected: details.nationality,
              onSelected: (choice) => edit(nationality: choice),
            ),
        ],
      ),
    );
  }
}
