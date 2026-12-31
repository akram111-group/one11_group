import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/routes/portal_access_guard.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../../domain/entities/calculator_household.dart';
import '../blocs/calculator_estimate/calculator_estimate_bloc.dart';
import '../widgets/calculator_estimate_breakdown.dart';
import '../widgets/calculator_comparison.dart';
import '../widgets/calculator_pdf_button.dart';
import '../widgets/calculator_result_scaffold.dart';
import '../widgets/calculator_styles.dart';

@RoutePage()
class CalculatorResultScreen extends StatefulWidget {
  const CalculatorResultScreen({
    required this.request,
    this.onConsultation,
    super.key,
  });
  final CalculatorEstimateRequest request;
  final ValueChanged<CalculatorEstimateRequest>? onConsultation;
  @override
  State<CalculatorResultScreen> createState() => _CalculatorResultScreenState();
}

class _CalculatorResultScreenState extends State<CalculatorResultScreen> {
  bool _leaving = false;
  static const _flow = {
    CalculatorRoute.name,
    CalculatorApplicantRoute.name,
    CalculatorHouseholdRoute.name,
    CalculatorResultRoute.name,
  };
  bool _openingCalendar = false;

  Future<void> _consult() async {
    if (_openingCalendar || _leaving) return;
    if (widget.onConsultation case final callback?) {
      callback(widget.request);
      return;
    }
    setState(() => _openingCalendar = true);
    try {
      await getIt<PortalAccessGuard>().openTab(context, () {
        if (_leaving || ModalRoute.of(context)?.isCurrent != true) return;
        _leaving = true;
        // A fresh tab opens Calendar even if the previous visit used List.
        context.router.root.replaceAll([
          HomeRoute(children: [AppointmentsRoute()]),
        ], updateExistingRoutes: false);
      });
    } finally {
      if (mounted) setState(() => _openingCalendar = false);
    }
  }

  Future<void> _restart() async {
    if (_leaving) return;
    _leaving = true;
    final router = context.router;
    router.popUntil(
      (route) => route.settings.name == CalculatorRoute.name || route.isFirst,
    );
    // A new screen key discards programme, applicant and household drafts.
    await router.replace(CalculatorRoute(key: UniqueKey()));
  }

  Future<void> _close() async {
    if (_leaving) return;
    _leaving = true;
    final router = context.router;
    router.popUntil((route) => !_flow.contains(route.settings.name));
    if (_flow.contains(router.current.name)) {
      await router.replaceAll([const HomeRoute()]);
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<CalculatorEstimateBloc>()
          ..add(CalculatorEstimateRequested(widget.request)),
    child: BlocConsumer<CalculatorEstimateBloc, CalculatorEstimateState>(
      listener: (context, state) {
        if (state is CalculatorEstimateFailure && state.data != null) {
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        }
      },
      builder: (context, state) {
        final busy = state is CalculatorEstimateLoading;
        final data = state.data;
        final Widget body;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        if (state is CalculatorComparison) {
          body = CalculatorComparisonView(
            requests: widget.request.individualRequests,
            comparison: state,
          );
        } else if (data is ProgrammeIneligible) {
          body = Text(
            rtl ? data.arabicMessage : data.message,
            style: context.titleMedium,
          );
        } else if (data is ProgrammeQuote) {
          body = CalculatorQuoteBreakdown(
            request: widget.request,
            quote: data,
            index: state is CalculatorEstimateSuccessful
                ? state.optionIndex
                : 0,
            onSelected: (index) => context.read<CalculatorEstimateBloc>().add(
              CalculatorOptionSelected(index),
            ),
          );
        } else if (data case final CalculatorCostEstimate estimate) {
          body = CalculatorEstimateBreakdown(
            estimate: estimate,
            request: widget.request,
          );
        } else if (data is CalculatorEstimateUnavailable) {
          body = Text(
            context.l10n.calculator_result_unavailable,
            key: const ValueKey('calculator-estimate-unavailable'),
            style: CalculatorStyles.text(
              context,
              AppTypography.accountDetailsDescription,
            ),
          );
        } else if (state is CalculatorEstimateFailure) {
          body = BaseErrorWidget(
            failure: state.failure,
            onRetry: () => context.read<CalculatorEstimateBloc>().add(
              CalculatorEstimateRequested(widget.request),
            ),
          );
        } else {
          body = const Center(child: CircularProgressIndicator.adaptive());
        }
        final types = state.selectedPdfTypes(
          widget.request.applicant.programme.id,
        );
        return CalculatorResultScaffold(
          body: body,
          shareButton: types.isEmpty
              ? null
              : CalculatorPdfButton(
                  key: ObjectKey(state),
                  request: widget.request,
                  selectedTypes: types,
                ),
          onBack: () => context.router.maybePop(),
          onClose: _close,
          onRestart: _restart,
          onConsultation: busy || _openingCalendar ? null : _consult,
        );
      },
    ),
  );
}
