import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../domain/entities/calculator_household.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/entities/calculator_programme.dart';
import '../blocs/calculator_applicant_cubit.dart';
import '../widgets/calculator_applicant_fields.dart';
import '../widgets/calculator_scaffold.dart';

@RoutePage()
class CalculatorApplicantScreen extends StatefulWidget {
  const CalculatorApplicantScreen({
    required this.programme,
    this.initialDraft,
    this.onDraftChanged,
    this.onContinue,
    this.householdDraft,
    this.onHouseholdChanged,
    super.key,
  });
  final CalculatorProgramme programme;
  final CalculatorApplicantDraft? initialDraft;
  final ValueChanged<CalculatorApplicantDraft>? onDraftChanged;
  final ValueChanged<CalculatorApplicantDetails>? onContinue;
  final CalculatorHouseholdDraft? householdDraft;
  final ValueChanged<CalculatorHouseholdDraft>? onHouseholdChanged;
  @override
  State<CalculatorApplicantScreen> createState() =>
      _CalculatorApplicantScreenState();
}

class _CalculatorApplicantScreenState extends State<CalculatorApplicantScreen> {
  CalculatorHouseholdDraft? _household;
  bool _openingHousehold = false;
  @override
  void initState() {
    super.initState();
    _household = widget.householdDraft;
  }

  Future<void> _continue(
    BuildContext context,
    CalculatorApplicantDetails details,
  ) async {
    if (widget.onContinue case final callback?) {
      callback(details);
      return;
    }
    if (_openingHousehold) return;
    _openingHousehold = true;
    try {
      await context.router.push(
        CalculatorHouseholdRoute(
          applicant: details,
          initialDraft: _household,
          onDraftChanged: (draft) {
            _household = draft;
            widget.onHouseholdChanged?.call(draft);
          },
        ),
      );
    } finally {
      _openingHousehold = false;
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<CalculatorApplicantCubit>()
          ..load(widget.programme.id, draft: widget.initialDraft),
    child:
        BlocConsumer<
          CalculatorApplicantCubit,
          RequestState<CalculatorApplicantSelection>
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
            final cubit = context.read<CalculatorApplicantCubit>();
            final data = state.data;
            final busy = state.status == RequestStatus.loading;
            return CalculatorScaffold(
              step: 2,
              title: context.l10n.calculator_about_title,
              description: context.l10n.calculator_about_description,
              onBack: () => context.router.maybePop(),
              onContinue: busy || data?.nationality == null
                  ? null
                  : () {
                      final details = CalculatorApplicantDetails(
                        programme: widget.programme,
                        nationality: data!.nationality!,
                        age: data.draft.age,
                      );
                      _continue(context, details);
                    },
              body: data != null
                  ? CalculatorApplicantFields(
                      data: data,
                      enabled: !busy,
                      onNationality: cubit.selectNationality,
                      onAge: cubit.changeAge,
                    )
                  : state.status == RequestStatus.failure
                  ? BaseErrorWidget(
                      failure: state.failure,
                      onRetry: () => cubit.load(
                        widget.programme.id,
                        draft: widget.initialDraft,
                      ),
                    )
                  : const Center(child: CircularProgressIndicator.adaptive()),
            );
          },
        ),
  );
}
