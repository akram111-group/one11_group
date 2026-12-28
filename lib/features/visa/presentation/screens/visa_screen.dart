import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../../domain/entities/visa_selection.dart';
import '../blocs/visa_requirements/visa_requirements_bloc.dart';
import '../blocs/visa_selection/visa_selection_bloc.dart';
import '../widgets/visa_check_dialog.dart';
import '../widgets/visa_country_selector.dart';
import '../widgets/visa_styles.dart';

@RoutePage()
class VisaScreen extends StatelessWidget {
  const VisaScreen({this.onCheck, super.key});
  final ValueChanged<VisaCheckRequest>? onCheck;

  void _check(BuildContext context, VisaCheckRequest request) {
    if (onCheck case final callback?) {
      callback(request);
      return;
    }
    context.read<VisaRequirementsBloc>().add(
      VisaRequirementsRequested(request),
    );
  }

  Future<void> _onResult(
    BuildContext context,
    VisaRequirementsState state,
  ) async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    switch (state) {
      case VisaRequirementsSuccessful(:final request, :final requirements):
        await context.router.push(
          VisaRequirementsRoute(request: request, requirements: requirements),
        );
      case VisaRequirementsEmpty(:final request):
        final contact = await VisaCheckDialog.show(context, request: request);
        if (contact && context.mounted) {
          await context.router.root.push(AppRouter.visaHelp);
        }
      case VisaRequirementsFailure(:final request, :final failure):
        final retry = await VisaCheckDialog.show(
          context,
          request: request,
          failure: failure,
        );
        if (retry && context.mounted) _check(context, request);
      case VisaRequirementsLoading() || VisaRequirementsInitial():
        return;
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            getIt<VisaSelectionBloc>()..add(VisaSelectionRequested()),
      ),
      BlocProvider(create: (_) => getIt<VisaRequirementsBloc>()),
    ],
    child: BlocListener<VisaRequirementsBloc, VisaRequirementsState>(
      listener: _onResult,
      child: BlocConsumer<VisaSelectionBloc, VisaSelectionState>(
        listenWhen: (_, state) =>
            state.data != null &&
            (state is VisaSelectionFailure || state is VisaSelectionSuccessful),
        listener: (context, state) {
          if (state is VisaSelectionFailure) {
            getIt<NavigationService>().showMessage(
              state.failure.localizedMessage(context),
            );
          } else if (context.read<VisaSelectionBloc>().savedNationality) {
            getIt<NavigationService>().showMessage(
              context.l10n.visa_passport_saved,
            );
          }
        },
        builder: (context, state) {
          final bloc = context.read<VisaSelectionBloc>();
          final data = state.data;
          final request = data?.request;
          final checking = context.select(
            (VisaRequirementsBloc bloc) =>
                bloc.state is VisaRequirementsLoading,
          );
          final busy = state is VisaSelectionLoading || checking;
          final Widget body;
          if (data == null) {
            body = state is VisaSelectionFailure
                ? BaseErrorWidget(
                    failure: state.failure,
                    onRetry: () => bloc.add(VisaSelectionRequested()),
                  )
                : const Center(child: CircularProgressIndicator.adaptive());
          } else {
            body = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state is VisaSelectionLoading) ...[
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
                    onSelected: (id) =>
                        bloc.add(VisaCountrySelected(field, id)),
                  ),
                ],
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    4.0.wMin,
                    16.0.hMax,
                    4.0.wMin,
                    0,
                  ),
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
                  loading: checking,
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
    ),
  );
}
