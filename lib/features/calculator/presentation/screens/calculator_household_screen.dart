import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/entities/calculator_household.dart';
import '../blocs/calculator_household_cubit.dart';
import '../widgets/calculator_family_counter.dart';
import '../widgets/calculator_scaffold.dart';
import '../widgets/calculator_styles.dart';

@RoutePage()
class CalculatorHouseholdScreen extends StatefulWidget {
  const CalculatorHouseholdScreen({
    required this.applicant,
    this.initialDraft,
    this.onDraftChanged,
    this.onEstimate,
    super.key,
  });
  final CalculatorApplicantDetails applicant;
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
    create: (_) =>
        getIt<CalculatorHouseholdCubit>()
          ..load(widget.applicant.programme.id, draft: widget.initialDraft),
    child:
        BlocConsumer<
          CalculatorHouseholdCubit,
          RequestState<CalculatorHouseholdSelection>
        >(
          listener: (context, state) {
            if (state.status == RequestStatus.success && state.data != null) {
              widget.onDraftChanged?.call(state.data!.draft);
            }
            if (state.status == RequestStatus.failure && state.data != null) {
              getIt<NavigationService>().showMessage(
                state.failure!.localizedMessage(context),
              );
            }
          },
          builder: (context, state) {
            final cubit = context.read<CalculatorHouseholdCubit>();
            final data = state.data;
            final busy = state.status == RequestStatus.loading;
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
                  ? state.status == RequestStatus.failure
                        ? BaseErrorWidget(
                            failure: state.failure,
                            onRetry: () => cubit.load(
                              widget.applicant.programme.id,
                              draft: widget.initialDraft,
                            ),
                          )
                        : const Center(
                            child: CircularProgressIndicator.adaptive(),
                          )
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
                            onChanged: (delta) => cubit.change(member, delta),
                          ),
                          if (data.options.requiresDetails)
                            for (var i = 0; i < data.draft.count(member); i++)
                              _RelativeFields(
                                key: ValueKey((member, i)),
                                index: i,
                                details:
                                    data.draft.details[(member, i)] ??
                                    RelativeDetails(member),
                                cubit: cubit,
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
                                color: context.colors.accountSupportingText,
                              ),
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
    required this.details,
    required this.cubit,
  });
  final int index;
  final RelativeDetails details;
  final CalculatorHouseholdCubit cubit;
  @override
  Widget build(BuildContext context) {
    final group = details.group;
    final t = context.l10n;
    final child =
        group == CalculatorFamilyMember.childUnder18 ||
        group == CalculatorFamilyMember.childAdult;
    void edit({String? age, String? relation}) {
      final current =
          cubit.state.data!.draft.details[(group, index)] ?? details;
      cubit.edit(
        group,
        index,
        RelativeDetails(
          group,
          age: age == null ? current.age : int.tryParse(age),
          childRelation: relation ?? current.childRelation,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          if (child)
            DropdownButtonFormField<String>(
              initialValue: details.childRelation,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: '${t.calc_relation} ${index + 1}',
              ),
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
            decoration: InputDecoration(
              labelText: '${t.calc_member_age} ${index + 1}',
              hintText: switch (group) {
                CalculatorFamilyMember.childUnder18 => '0–17',
                CalculatorFamilyMember.childAdult => '18–30',
                _ => '0–120',
              },
            ),
            onChanged: (v) => edit(age: v),
          ),
        ],
      ),
    );
  }
}
