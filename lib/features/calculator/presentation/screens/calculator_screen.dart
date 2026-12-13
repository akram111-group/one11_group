import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/entities/calculator_household.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/calculator_programme.dart';
import '../blocs/calculator_selection_cubit.dart';
import '../widgets/calculator_programme_grid.dart';
import '../widgets/calculator_scaffold.dart';

@RoutePage()
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({this.onContinue, super.key});

  /// Optional custom handoff; the default route opens applicant details.
  final ValueChanged<CalculatorProgramme>? onContinue;
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  CalculatorApplicantDraft? _draft;
  CalculatorHouseholdDraft? _household;
  bool _openingApplicants = false;
  Future<void> _continue(
    BuildContext context,
    CalculatorProgramme programme,
  ) async {
    if (widget.onContinue case final callback?) {
      callback(programme);
      return;
    }
    if (_openingApplicants) return;
    _openingApplicants = true;
    try {
      await context.router.push(
        CalculatorApplicantRoute(
          programme: programme,
          initialDraft: _draft,
          householdDraft: _household,
          onHouseholdChanged: (draft) => _household = draft,
          onDraftChanged: (draft) => _draft = draft,
        ),
      );
    } finally {
      _openingApplicants = false;
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<CalculatorSelectionCubit>()..load(),
    child:
        BlocConsumer<
          CalculatorSelectionCubit,
          RequestState<CalculatorSelectionData>
        >(
          listenWhen: (_, state) =>
              state.status == RequestStatus.failure && state.data != null,
          listener: (context, state) => getIt<NavigationService>().showMessage(
            state.failure!.localizedMessage(context),
          ),
          builder: (context, state) {
            final data = state.data;
            final selected = data?.selected;
            final busy = state.status == RequestStatus.loading;
            final Widget body;
            if (data == null) {
              body = state.status == RequestStatus.failure
                  ? BaseErrorWidget(
                      failure: state.failure,
                      onRetry: context.read<CalculatorSelectionCubit>().load,
                    )
                  : const Center(child: CircularProgressIndicator.adaptive());
            } else if (data.catalogue.programmes.isEmpty) {
              body = const BaseEmptyWidget();
            } else {
              body = CalculatorProgrammeGrid(
                programmes: data.catalogue.programmes,
                selectedId: data.selectedId,
                onSelected: busy
                    ? null
                    : context.read<CalculatorSelectionCubit>().select,
              );
            }
            return CalculatorScaffold(
              body: body,
              onBack: () => context.router.maybePop(),
              onContinue: selected == null || busy
                  ? null
                  : () => _continue(context, selected),
            );
          },
        ),
  );
}
