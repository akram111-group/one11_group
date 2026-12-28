import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import '../../../../injection.dart';
import '../../domain/entities/suggestion.dart';
import '../blocs/suggestion/suggestion_bloc.dart';
import '../ui-models/suggestion_input.dart';
import '../ui-models/suggestion_mobile_validator.dart';
import 'suggestion_styles.dart';

class SuggestionSheet extends StatelessWidget {
  const SuggestionSheet({super.key});
  static Future<void> show(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final success = context.l10n.suggestion_success;
    final sent = await BaseSheet.show<bool>(
      context,
      useRootNavigator: true,
      showDragHandle: false,
      padding: EdgeInsetsDirectional.fromSTEB(
        24.0.wMin,
        24.0.hMax,
        24.0.wMin,
        BaseSheet.rootBottomPadding(context, 36.0.hMax),
      ),
      builder: (_) => BlocProvider(
        create: (_) => getIt<SuggestionBloc>(),
        child: const SuggestionSheet(),
      ),
    );
    if (sent == true) getIt<NavigationService>().showMessage(success);
  }

  void _send(BuildContext context, SuggestionInputForm form) {
    final bloc = context.read<SuggestionBloc>();
    if (form.form.disabled || bloc.state is SuggestionLoading) return;
    for (final control in [
      form.firstNameControl,
      form.emailControl,
      form.mobileControl,
      form.messageControl,
    ]) {
      control.updateValue(control.value?.trim());
    }
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final value = form.model;
    form.form.markAsDisabled();
    bloc.add(
      SuggestionSubmitted(
        Suggestion(
          firstName: value.firstName,
          email: value.email,
          mobile: value.mobile.isEmpty ? null : value.mobile,
          message: value.message,
        ),
      ),
    );
  }

  void _showErrors(SuggestionInputForm form, SuggestionFailure state) {
    form.form.markAsEnabled();
    final failure = state.failure;
    if (failure is ServerFailure) {
      final controls = {
        'name': form.firstNameControl,
        'email': form.emailControl,
        'mobile': form.mobileControl,
        'body': form.messageControl,
      };
      for (final entry in failure.fieldErrors.entries) {
        final control = controls[entry.key];
        if (control != null && entry.value.isNotEmpty) {
          control.setErrors({
            ...control.errors,
            'server': entry.value.first,
          }, markAsDirty: false);
          control.markAsTouched();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => SuggestionInputFormBuilder(
    model: const SuggestionInput(),
    builder: (context, form, _) =>
        BlocConsumer<SuggestionBloc, SuggestionState>(
          listener: (context, state) {
            if (state is SuggestionFailure) {
              _showErrors(form, state);
            } else if (state is SuggestionSuccessful) {
              Navigator.of(context).pop(true);
            }
          },
          builder: (context, state) {
            final a = Assets.icons.svg.suggestion;
            final busy = state is SuggestionLoading;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  key: const ValueKey('suggestion-sheet'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ExcludeSemantics(
                        child: Container(
                          width: 40.0.wMin,
                          height: 4.0.hMax,
                          decoration: BoxDecoration(
                            color: context.theme.brightness == Brightness.light
                                ? context.colors.ink900Alpha12
                                : context.colors.warmGray600,
                            borderRadius: BorderRadius.circular(2.0.r),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 20.0.hMax),
                    Center(
                      child: ExcludeSemantics(
                        child: Container(
                          width: 80.0.wMin,
                          height: 80.0.wMin,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.theme.brightness == Brightness.light
                                ? context.colors.gold100
                                : context.colors.gold900,
                          ),
                          child: SuggestionStyles.icon(
                            context,
                            a.idea,
                            size: 44,
                            color: context.theme.brightness == Brightness.light
                                ? context.colors.warmGray800
                                : context.colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.0.hMax),
                    Semantics(
                      header: true,
                      child: Text(
                        context.l10n.account_suggestion,
                        textAlign: TextAlign.center,
                        style: SuggestionStyles.text(
                          context,
                          AppTypography.suggestionTitle,
                        ),
                      ),
                    ),
                    SizedBox(height: 6.0.hMax),
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 300.0.wMin),
                        child: Text(
                          context.l10n.suggestion_description,
                          textAlign: TextAlign.center,
                          style: SuggestionStyles.text(
                            context,
                            AppTypography.suggestionDescription,
                            color: context.colors.secondaryText,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 20.0.hMax),
                    BaseReactiveTextField(
                      key: const ValueKey('suggestion-name'),
                      control: form.firstNameControl,
                      label: context.l10n.first_name,
                      decoration: SuggestionStyles.field(
                        context,
                        context.l10n.first_name,
                        icon: a.person,
                      ),
                      textStyle: SuggestionStyles.text(
                        context,
                        AppTypography.input,
                      ),
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.givenName],
                      autocorrect: false,
                      enableSuggestions: false,
                    ),
                    SizedBox(height: 12.0.hMax),
                    BaseReactiveTextField(
                      key: const ValueKey('suggestion-email'),
                      control: form.emailControl,
                      label: context.l10n.email_address,
                      decoration: SuggestionStyles.field(
                        context,
                        context.l10n.email_address,
                        icon: a.email,
                      ),
                      textStyle: SuggestionStyles.text(
                        context,
                        AppTypography.input,
                      ),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      enableSuggestions: false,
                      textDirection: TextDirection.ltr,
                      useAmbientLayout: true,
                    ),
                    SizedBox(height: 12.0.hMax),
                    BaseReactiveTextField(
                      key: const ValueKey('suggestion-mobile'),
                      control: form.mobileControl,
                      validationMessages: {
                        SuggestionMobileValidator.validationKey: (_) =>
                            context.l10n.suggestion_mobile_error,
                      },
                      label: context.l10n.suggestion_mobile,
                      decoration: SuggestionStyles.field(
                        context,
                        context.l10n.suggestion_mobile,
                        icon: a.phone,
                      ),
                      textStyle: SuggestionStyles.text(
                        context,
                        AppTypography.input,
                      ),
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [LatinDigitsInputFormatter()],
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      autocorrect: false,
                      enableSuggestions: false,
                      textDirection: TextDirection.ltr,
                      useAmbientLayout: true,
                    ),
                    SizedBox(height: 12.0.hMax),
                    BaseReactiveTextField(
                      key: const ValueKey('suggestion-message'),
                      control: form.messageControl,
                      label: context.l10n.suggestion_message,
                      decoration: SuggestionStyles.field(
                        context,
                        context.l10n.suggestion_message,
                        multiline: true,
                      ),
                      textStyle: SuggestionStyles.text(
                        context,
                        AppTypography.input,
                      ),
                      maxLines: 2,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                    ),
                    if (state is SuggestionFailure)
                      Padding(
                        padding: EdgeInsets.only(top: 12.0.hMax),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            state.failure.localizedMessage(context),
                            style: SuggestionStyles.text(
                              context,
                              AppTypography.caption,
                              color: context.colors.error,
                            ),
                          ),
                        ),
                      ),
                    SizedBox(height: 12.0.hMax),
                    BaseElevatedButton.primary(
                      key: const ValueKey('suggestion-send'),
                      label: context.l10n.suggestion_send,
                      loading: busy,
                      onPressed: () => _send(context, form),
                      trailing: SuggestionStyles.icon(
                        context,
                        a.send,
                        size: 18,
                        color: context.colors.brown950,
                      ),
                      iconSpacing: 8,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.colors.gold500,
                        foregroundColor: context.colors.brown950,
                        elevation: 0,
                        minimumSize: Size.fromHeight(56.0.hMax),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.0.wMin,
                          vertical: 16.0.hMax,
                        ),
                        shape: const StadiumBorder(),
                        textStyle: SuggestionStyles.text(
                          context,
                          AppTypography.suggestionAction,
                        ),
                      ),
                    ),
                  ],
                ),
                PositionedDirectional(
                  top: -6.0.hMax,
                  end: -6.0.wMin,
                  child: IconButton(
                    key: const ValueKey('suggestion-close'),
                    tooltip: context.l10n.suggestion_close,
                    onPressed: () => Navigator.of(context).pop(false),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    padding: EdgeInsets.all(6.0.wMin),
                    icon: Container(
                      width: 36.0.wMin,
                      height: 36.0.wMin,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.colors.accountCardSurface,
                        shape: BoxShape.circle,
                      ),
                      child: SuggestionStyles.icon(
                        context,
                        a.close,
                        size: 16,
                        color: context.colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
  );
}
