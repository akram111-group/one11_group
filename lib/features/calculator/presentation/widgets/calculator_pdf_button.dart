import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/calculator_household.dart';
import '../blocs/calculator_pdf/calculator_pdf_bloc.dart';
import 'calculator_styles.dart';

class CalculatorPdfButton extends StatelessWidget {
  const CalculatorPdfButton({
    required this.request,
    required this.selectedTypes,
    super.key,
  });

  final CalculatorEstimateRequest request;
  final Map<String, int> selectedTypes;

  Future<void> _onState(BuildContext context, CalculatorPdfState state) async {
    if (ModalRoute.of(context)?.isCurrent != true) {
      if (state is CalculatorPdfReady) {
        context.read<CalculatorPdfBloc>().add(CalculatorPdfDismissed());
      }
      return;
    }
    final error = context.l10n.calculator_pdf_error;
    if (state is CalculatorPdfFailure) {
      getIt<NavigationService>().showMessage(error);
    } else if (state is CalculatorPdfReady) {
      final bloc = context.read<CalculatorPdfBloc>();
      try {
        final result = await getIt<AppShareUtils>().sharePdf(
          context,
          state.bytes,
          '111-Group-Estimate.pdf',
        );
        if (context.mounted && result.status == ShareResultStatus.unavailable) {
          getIt<NavigationService>().showMessage(error);
        }
      } on Exception {
        if (context.mounted) getIt<NavigationService>().showMessage(error);
      } finally {
        if (!bloc.isClosed) bloc.add(CalculatorPdfDismissed());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = 1 + request.applicant.additionalProgrammes.length;
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlocProvider(
          key: ValueKey(language),
          create: (_) => getIt<CalculatorPdfBloc>(),
          child: BlocConsumer<CalculatorPdfBloc, CalculatorPdfState>(
            listener: _onState,
            builder: (context, state) {
              final waiting =
                  state is CalculatorPdfLoading || state is CalculatorPdfReady;
              return OutlinedButton.icon(
                key: const ValueKey('calculator-share-pdf'),
                onPressed: waiting
                    ? null
                    : () => context.read<CalculatorPdfBloc>().add(
                        CalculatorPdfRequested(
                          request,
                          selectedTypes,
                          language,
                        ),
                      ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.colors.onSurface,
                  minimumSize: Size.fromHeight(52.0.hMax),
                  shape: const StadiumBorder(),
                  textStyle: CalculatorStyles.text(
                    context,
                    AppTypography.button,
                  ),
                ),
                icon: waiting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded, size: 20),
                label: Text(
                  waiting
                      ? context.l10n.calculator_pdf_loading
                      : context.l10n.calculator_share_pdf,
                  textAlign: TextAlign.center,
                ),
              );
            },
          ),
        ),
        if (selectedTypes.length < total)
          Padding(
            padding: EdgeInsets.only(top: 8.0.hMax),
            child: Text(
              context.l10n.calculator_pdf_partial(selectedTypes.length, total),
              textAlign: TextAlign.center,
              style: CalculatorStyles.text(
                context,
                AppTypography.calculatorFamilySummary,
                color: context.colors.secondaryText,
              ),
            ),
          ),
      ],
    );
  }
}
