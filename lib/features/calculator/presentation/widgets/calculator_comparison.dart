import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../../domain/entities/calculator_household.dart';
import '../blocs/calculator_estimate/calculator_estimate_bloc.dart';
import 'calculator_estimate_breakdown.dart';
import 'calculator_styles.dart';

class CalculatorComparisonView extends StatelessWidget {
  const CalculatorComparisonView({
    required this.requests,
    required this.comparison,
    super.key,
  });
  final List<CalculatorEstimateRequest> requests;
  final CalculatorComparison comparison;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        context.l10n.calculator_compare,
        style: CalculatorStyles.text(
          context,
          AppTypography.accountDetailsTitle,
        ),
      ),
      const SizedBox(height: 16),
      for (final request in requests)
        Padding(
          key: ValueKey('calculator-country-${request.applicant.programme.id}'),
          padding: const EdgeInsets.only(bottom: 12),
          child: _CountryEstimate(
            request: request,
            state: comparison.entries[request.applicant.programme.id]!,
          ),
        ),
    ],
  );
}

class _CountryEstimate extends StatelessWidget {
  const _CountryEstimate({required this.request, required this.state});
  final CalculatorEstimateRequest request;
  final CalculatorEstimateState state;

  @override
  Widget build(BuildContext context) {
    final programme = request.applicant.programme;
    final title = Text(
      CalculatorStyles.name(context, programme),
      style: CalculatorStyles.text(
        context,
        AppTypography.calculatorProgrammeTitle,
      ),
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final bloc = context.read<CalculatorEstimateBloc>();
    final current = state;
    final data = current.data;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );
    final Widget body;
    if (current is CalculatorEstimateSuccessful &&
        (data is ProgrammeQuote || data is CalculatorCostEstimate)) {
      final cost = data is ProgrammeQuote
          ? data.costs[current.optionIndex]
          : null;
      final breakdown = data is ProgrammeQuote
          ? CalculatorQuoteBreakdown(
              request: request,
              quote: data,
              index: current.optionIndex,
              showProgramme: false,
              onSelected: (index) => bloc.add(
                CalculatorOptionSelected(index, programmeId: programme.id),
              ),
            )
          : CalculatorEstimateBreakdown(
              estimate: data as CalculatorCostEstimate,
              request: request,
            );
      body = ExpansionTile(
        title: title,
        shape: shape,
        collapsedShape: shape,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        subtitle: cost == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rtl ? cost.arabicName : cost.name,
                    style: CalculatorStyles.text(
                      context,
                      AppTypography.calculatorProgrammeDescription,
                      color: context.colors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    cost.cost,
                    textDirection: TextDirection.ltr,
                    style: CalculatorStyles.text(
                      context,
                      AppTypography.calculatorResultRowAmount,
                    ),
                  ),
                ],
              ),
        children: [breakdown],
      );
    } else {
      body = Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            const SizedBox(height: 8),
            if (current is CalculatorEstimateLoading)
              LinearProgressIndicator(color: context.colors.gold500)
            else if (current is CalculatorEstimateFailure) ...[
              Text(current.failure.localizedMessage(context)),
              TextButton(
                key: ValueKey('calculator-retry-${programme.id}'),
                onPressed: () =>
                    bloc.add(CalculatorEstimateRetryRequested(request)),
                child: Text(context.l10n.retry_action),
              ),
            ] else if (data is ProgrammeIneligible)
              Text(rtl ? data.arabicMessage : data.message)
            else
              Text(context.l10n.calculator_result_unavailable),
          ],
        ),
      );
    }
    return Material(
      color: context.colors.accountCardSurface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: body,
    );
  }
}
