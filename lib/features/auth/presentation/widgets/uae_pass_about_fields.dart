import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/widgets/date_picker/base_reactive_date_picker.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../ui-models/birth_date_validator.dart';
import '../ui-models/uae_pass_sign_up_input.dart';
import 'auth_styles.dart';

class UaePassAboutFields extends StatelessWidget {
  const UaePassAboutFields({required this.form, super.key});
  final UaePassSignUpInputForm form;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.auth;
    final style = AuthStyles.text(context, AppTypography.input);
    final first = BaseReactiveTextField(
      key: const ValueKey('uae-pass-first-name'),
      control: form.firstNameControl,
      label: context.l10n.first_name,
      textStyle: style,
      decoration: AuthStyles.field(
        context,
        hint: context.l10n.first_name,
        icon: assets.uaeName,
      ),
      keyboardType: TextInputType.name,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.givenName],
      autocorrect: false,
      enableSuggestions: false,
    );
    final last = BaseReactiveTextField(
      key: const ValueKey('uae-pass-last-name'),
      control: form.lastNameControl,
      label: context.l10n.last_name,
      textStyle: style,
      decoration: AuthStyles.field(context, hint: context.l10n.last_name),
      keyboardType: TextInputType.name,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.familyName],
      autocorrect: false,
      enableSuggestions: false,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BaseReactiveTextField(
          key: const ValueKey('uae-pass-emirates-id'),
          control: form.emiratesIdControl,
          label: context.l10n.emirates_id_optional,
          textStyle: style,
          decoration: AuthStyles.field(
            context,
            hint: context.l10n.emirates_id_optional,
            icon: assets.uaeId,
          ),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
        ),
        SizedBox(height: 12.0.hMax),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(16) > 20) {
              return Column(
                children: [
                  first,
                  SizedBox(height: 12.0.hMax),
                  last,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                SizedBox(width: 8.0.wMin),
                Expanded(child: last),
              ],
            );
          },
        ),
        SizedBox(height: 12.0.hMax),
        ReactiveValueListenableBuilder<DateTime>(
          formControl: form.dateOfBirthControl,
          builder: (context, control, child) => BaseReactiveDatePicker(
            key: const ValueKey('uae-pass-birth-date'),
            control: form.dateOfBirthControl,
            label: context.l10n.date_of_birth,
            firstDate: DateTime(1900),
            lastDate: DateUtils.dateOnly(DateTime.now()),
            dateFormatPattern: 'dd / MM / yyyy',
            initialDatePickerMode: DatePickerMode.year,
            compact: true,
            textStyle: style.copyWith(
              color: control.value == null
                  ? context.colors.muted
                  : context.colors.onSurface,
            ),
            decoration: AuthStyles.field(context, icon: assets.uaeCalendar)
                .copyWith(
                  suffixIconConstraints: BoxConstraints(minWidth: 48.0.wMin),
                  suffixIcon: SizedBox(
                    width: 48.0.wMin,
                    child: Center(
                      child: AuthAssetIcon(
                        asset: assets.uaeDateChevron,
                        size: 16,
                      ),
                    ),
                  ),
                ),
            validationMessages: {
              BirthDateValidator.validationKey: (_) =>
                  context.l10n.birth_date_future_error,
            },
          ),
        ),
      ],
    );
  }
}
