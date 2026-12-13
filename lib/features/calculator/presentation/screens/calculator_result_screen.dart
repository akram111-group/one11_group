import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../../domain/entities/calculator_household.dart';
import '../blocs/calculator_estimate_cubit.dart';
import '../widgets/calculator_estimate_breakdown.dart';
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
    create: (_) => getIt<CalculatorEstimateCubit>()..load(widget.request),
    child:
        BlocConsumer<
          CalculatorEstimateCubit,
          RequestState<CalculatorEstimateOutcome>
        >(
          listener: (context, state) {
            if (state.status == RequestStatus.failure && state.data != null) {
              getIt<NavigationService>().showMessage(
                state.failure!.localizedMessage(context),
              );
            }
          },
          builder: (context, state) {
            final busy = state.status == RequestStatus.loading;
            final data = state.data;
            final Widget body;
            if (data case final CalculatorCostEstimate estimate) {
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
            } else if (state.status == RequestStatus.failure) {
              body = BaseErrorWidget(
                failure: state.failure,
                onRetry: () => context.read<CalculatorEstimateCubit>().load(
                  widget.request,
                ),
              );
            } else {
              body = const Center(child: CircularProgressIndicator.adaptive());
            }
            return CalculatorResultScaffold(
              body: body,
              onBack: () => context.router.maybePop(),
              onClose: _close,
              onRestart: _restart,
              onConsultation: busy
                  ? null
                  : () {
                      if (widget.onConsultation case final callback?) {
                        callback(widget.request);
                      } else {
                        getIt<NavigationService>().showMessage(
                          context.l10n.page_unavailable_message,
                        );
                      }
                    },
            );
          },
        ),
  );
}
