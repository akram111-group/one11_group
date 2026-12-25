import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../../domain/entities/visa_selection.dart';
import '../blocs/visa_selection_cubit.dart';
import '../widgets/visa_country_selector.dart';
import '../widgets/visa_styles.dart';
import '../widgets/visa_trip_dialog.dart';

@RoutePage()
class VisaScreen extends StatefulWidget {
  const VisaScreen({this.onCheck, super.key});
  final ValueChanged<VisaCheckRequest>? onCheck;
  @override
  State<VisaScreen> createState() => _VisaScreenState();
}

class _VisaScreenState extends State<VisaScreen> {
  bool _openingResults = false;
  Future<void> _check(BuildContext context, VisaCheckRequest request) async {
    if (widget.onCheck case final callback?) {
      callback(request);
      return;
    }
    if (_openingResults) return;
    _openingResults = true;
    try {
      final options = context.read<VisaSelectionCubit>().state.data!.options;
      if (options.requiresItinerary) {
        final trip = await showDialog<VisaTrip>(
          context: context,
          builder: (_) =>
              VisaTripDialog(request: request, countries: options.passports),
        );
        if (!context.mounted || trip == null) return;
        request = VisaCheckRequest(
          passport: request.passport,
          destination: request.destination,
          residencyPermit: request.residencyPermit,
          trip: trip,
        );
      }
      await context.router.push(VisaRequirementsRoute(request: request));
    } finally {
      _openingResults = false;
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<VisaSelectionCubit>()..load(),
    child: BlocConsumer<VisaSelectionCubit, RequestState<VisaSelectionData>>(
      listenWhen: (_, state) =>
          state.data != null &&
          (state.status == RequestStatus.failure ||
              state.status == RequestStatus.success),
      listener: (context, state) {
        if (state.status == RequestStatus.failure) {
          getIt<NavigationService>().showMessage(
            state.failure!.localizedMessage(context),
          );
        } else if (context.read<VisaSelectionCubit>().savedNationality) {
          getIt<NavigationService>().showMessage(
            context.l10n.visa_passport_saved,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<VisaSelectionCubit>();
        final data = state.data;
        final request = data?.request;
        final busy = state.status == RequestStatus.loading;
        final Widget body;
        if (data == null) {
          body = state.status == RequestStatus.failure
              ? BaseErrorWidget(failure: state.failure, onRetry: cubit.load)
              : const Center(child: CircularProgressIndicator.adaptive());
        } else {
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (busy) ...[
                const LinearProgressIndicator(),
                SizedBox(height: 12.0.hMax),
              ],
              for (final field in VisaField.values) ...[
                if (field != VisaField.passport) SizedBox(height: 12.0.hMax),
                VisaCountrySelector(
                  field: field,
                  choices: data.options.choices(field),
                  country: data.country(field),
                  enabled: !busy,
                  onSelected: (id) => cubit.select(field, id),
                ),
              ],
              Padding(
                padding: EdgeInsets.fromLTRB(4.0.wMin, 16.0.hMax, 4.0.wMin, 0),
                child: Text(
                  context.l10n.visa_hint,
                  style: VisaStyles.text(
                    context,
                    AppTypography.visaHint,
                    color: context.colors.accountSupportingText,
                  ),
                ),
              ),
            ],
          );
        }
        return AccountEditorScaffold(
          title: context.l10n.visa_title,
          description: context.l10n.visa_description,
          headerGap: 32,
          backLabel: context.l10n.visa_back,
          backButtonKey: const ValueKey('visa-back'),
          onBack: () => context.router.maybePop(),
          body: body,
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BaseElevatedButton.primary(
                key: const ValueKey('visa-check'),
                label: context.l10n.visa_check,
                onPressed: request == null || busy
                    ? null
                    : () {
                        _check(context, request);
                      },
                leading: VisaStyles.icon(
                  context,
                  Assets.icons.svg.visa.check,
                  size: 20,
                  color: context.colors.brown950,
                ),
                iconSpacing: 8,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.gold500,
                  foregroundColor: context.colors.brown950,
                  minimumSize: Size.fromHeight(56.0.hMax),
                  elevation: 0,
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.0.wMin,
                    vertical: 16.0.hMax,
                  ),
                  textStyle: VisaStyles.text(context, AppTypography.button),
                ),
              ),
              SizedBox(height: 16.0.hMax),
              Text(
                context.l10n.visa_disclaimer,
                textAlign: TextAlign.center,
                style: VisaStyles.text(
                  context,
                  AppTypography.visaDisclaimer,
                  color: context.colors.accountSupportingText,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
