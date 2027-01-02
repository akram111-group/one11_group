import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/entities/calculator_household.dart';
import '../../domain/entities/calculator_programme.dart';
import '../blocs/calculator_applicant/calculator_applicant_bloc.dart';
import '../widgets/calculator_applicant_fields.dart';
import '../widgets/calculator_scaffold.dart';

@RoutePage()
class CalculatorApplicantScreen extends StatefulWidget {
  const CalculatorApplicantScreen({
    required this.programme,
    this.additionalProgrammes = const [],
    this.initialDraft,
    this.onDraftChanged,
    this.onContinue,
    this.householdDraft,
    this.onHouseholdChanged,
    super.key,
  });
  final CalculatorProgramme programme;
  final List<CalculatorProgramme> additionalProgrammes;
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
    List<CalculatorNationality> nationalities,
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
          nationalities: nationalities,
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
    create: (_) => getIt<CalculatorApplicantBloc>()
      ..add(
        CalculatorApplicantRequested(
          widget.programme.id,
          draft: widget.initialDraft,
        ),
      ),
    child: BlocConsumer<CalculatorApplicantBloc, CalculatorApplicantState>(
      listener: (context, state) {
        if (state is CalculatorApplicantSuccessful && state.data != null) {
          widget.onDraftChanged?.call(state.data!.draft);
        }
        if (state is CalculatorApplicantFailure && state.data != null) {
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        }
      },
      builder: (context, state) {
        final bloc = context.read<CalculatorApplicantBloc>();
        final data = state.data;
        final busy = state is CalculatorApplicantLoading;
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
                    additionalProgrammes: widget.additionalProgrammes,
                    nationality: data!.nationality!,
                    age: data.draft.age,
                  );
                  _continue(context, details, data.options.nationalities);
                },
          body: data != null
              ? CalculatorApplicantFields(
                  data: data,
                  enabled: !busy,
                  onNationality: (value) =>
                      bloc.add(CalculatorApplicantNationalitySelected(value)),
                  onAge: (value) =>
                      bloc.add(CalculatorApplicantAgeChanged(value)),
                )
              : state is CalculatorApplicantFailure
              ? BaseErrorWidget(
                  failure: state.failure,
                  onRetry: () => bloc.add(
                    CalculatorApplicantRequested(
                      widget.programme.id,
                      draft: widget.initialDraft,
                    ),
                  ),
                )
              : const Center(child: CircularProgressIndicator.adaptive()),
        );
      },
    ),
  );
}
