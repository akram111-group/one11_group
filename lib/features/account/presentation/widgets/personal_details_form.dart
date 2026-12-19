import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/date_picker/base_reactive_date_picker.dart';
import '../../../../core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import '../../../auth/domain/entities/dialing_country.dart';
import '../../../auth/presentation/ui-models/birth_date_validator.dart';
import '../../domain/entities/personal_details.dart';
import '../../domain/entities/profile_photo_upload.dart';
import '../ui-models/personal_details_input.dart';
import 'account_avatar.dart';
import 'account_styles.dart';
import 'personal_details_styles.dart';

class PersonalDetailsForm extends StatelessWidget {
  const PersonalDetailsForm({
    required this.form,
    required this.details,
    required this.onPhoto,
    this.photo,
    this.busy = false,
    this.pickingPhoto = false,
    super.key,
  });
  final PersonalDetailsInputForm form;
  final PersonalDetails details;
  final ProfilePhotoUpload? photo;
  final VoidCallback onPhoto;
  final bool busy, pickingPhoto;

  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.accountDetails;
    final style = AccountStyles.text(context, AppTypography.input);
    Widget field(
      String key,
      FormControl<String> control,
      String label, {
      SvgGenImage? icon,
      TextInputType type = TextInputType.name,
      Iterable<String>? autofill,
    }) => BaseReactiveTextField(
      key: ValueKey(key),
      control: control,
      label: label,
      textStyle: style,
      decoration: PersonalDetailsStyles.field(context, hint: label, icon: icon),
      keyboardType: type,
      textDirection: type == TextInputType.emailAddress
          ? TextDirection.ltr
          : null,
      textInputAction: TextInputAction.next,
      autofillHints: autofill,
      autocorrect: false,
      enableSuggestions: false,
    );
    Widget heading(String text) => Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        4.0.wMin,
        20.0.hMax,
        4.0.wMin,
        8.0.hMax,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AccountStyles.text(
            context,
            AppTypography.accountSection,
            color: context.colors.accountSupportingText,
          ),
        ),
      ),
    );
    final first = field(
      'details-first-name',
      form.firstNameControl,
      context.l10n.first_name,
      icon: a.person,
      autofill: const [AutofillHints.givenName],
    );
    final last = field(
      'details-last-name',
      form.lastNameControl,
      context.l10n.last_name,
      autofill: const [AutofillHints.familyName],
    );
    final phone = BaseReactiveTextField(
      key: const ValueKey('details-phone'),
      control: form.phoneControl,
      label: context.l10n.mobile_number,
      textStyle: style,
      decoration: PersonalDetailsStyles.field(
        context,
        hint: context.l10n.mobile_number,
        icon: a.phone,
      ),
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      onSubmitted: () => FocusManager.instance.primaryFocus?.unfocus(),
      autofillHints: const [AutofillHints.telephoneNumberNational],
      textDirection: TextDirection.ltr,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [
        const LatinDigitsInputFormatter(),
        FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
        LengthLimitingTextInputFormatter(20),
      ],
    );
    final country = BaseReactiveDropDown<DialingCountry>(
      control: form.countryControl,
      label: context.l10n.country_calling_code,
      searchTerms: (item) => item?.searchTerms ?? [],
      optionLabel: (item) => item == null
          ? ''
          : '${item.flag} ${item.label(Directionality.of(context) == TextDirection.rtl)}',
      textStyle: AccountStyles.text(context, AppTypography.phonePrefix),
      decoration: PersonalDetailsStyles.field(context),
      icon: PersonalDetailsStyles.icon(context, a.chevron, size: 14),
      iconSize: 14.0.wMin,
      selectedItemBuilder: (context) => [
        for (final country in DialingCountry.values) _Country(country: country),
      ],
      items: [
        for (final country in DialingCountry.values)
          DropdownMenuItem(
            value: country,
            child: _Country(country: country),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              enabled: !busy && !pickingPhoto,
              label: context.l10n.details_change_photo,
              child: Tooltip(
                message: context.l10n.details_change_photo,
                child: InkWell(
                  key: const ValueKey('details-change-photo'),
                  onTap: busy || pickingPhoto ? null : onPhoto,
                  child: SizedBox.square(
                    dimension: 72.0.wMin,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AccountAvatar(
                          name: '${details.firstName} ${details.lastName}',
                          avatar: details.avatar,
                          preview: photo?.bytes,
                          size: 72,
                        ),
                        PositionedDirectional(
                          end: -4.0.wMin,
                          bottom: -4.0.wMin,
                          child: Container(
                            width: 32.0.wMin,
                            height: 32.0.wMin,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: context.colors.accountCardSurface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.colors.surface,
                                width: 2.0.wMin,
                              ),
                            ),
                            child: pickingPhoto
                                ? SizedBox.square(
                                    dimension: 15.0.wMin,
                                    child:
                                        const CircularProgressIndicator.adaptive(
                                          strokeWidth: 2,
                                        ),
                                  )
                                : PersonalDetailsStyles.icon(
                                    context,
                                    a.camera,
                                    size: 15,
                                    color: context.colors.onSurface,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 16.0.wMin),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.details_photo,
                    style: AccountStyles.text(
                      context,
                      AppTypography.selectedValue,
                    ),
                  ),
                  Text(
                    context.l10n.details_photo_hint,
                    style: AccountStyles.text(
                      context,
                      AppTypography.caption,
                      color: context.colors.accountSupportingText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        heading(context.l10n.details_name),
        LayoutBuilder(
          builder: (context, bounds) =>
              bounds.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 20
              ? Column(
                  children: [
                    first,
                    SizedBox(height: 8.0.hMax),
                    last,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: first),
                    SizedBox(width: 8.0.wMin),
                    Expanded(child: last),
                  ],
                ),
        ),
        heading(context.l10n.date_of_birth),
        BaseReactiveDatePicker(
          key: const ValueKey('details-birth-date'),
          control: form.dateOfBirthControl,
          label: context.l10n.date_of_birth,
          firstDate: DateTime(1900),
          lastDate: DateUtils.dateOnly(DateTime.now()),
          initialDatePickerMode: DatePickerMode.year,
          dateFormatPattern: 'dd MMM yyyy',
          compact: true,
          textStyle: style,
          decoration: PersonalDetailsStyles.field(context, icon: a.calendar),
          validationMessages: {
            BirthDateValidator.validationKey: (_) =>
                context.l10n.birth_date_future_error,
          },
        ),
        heading(context.l10n.details_contact),
        field(
          'details-email',
          form.emailControl,
          context.l10n.email_address,
          icon: a.email,
          type: TextInputType.emailAddress,
          autofill: const [AutofillHints.email],
        ),
        SizedBox(height: 8.0.hMax),
        LayoutBuilder(
          builder: (context, bounds) =>
              bounds.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 20
              ? Column(
                  children: [
                    country,
                    SizedBox(height: 8.0.hMax),
                    phone,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 130.0.wMin, child: country),
                    SizedBox(width: 8.0.wMin),
                    Expanded(child: phone),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Country extends StatelessWidget {
  const _Country({required this.country});
  final DialingCountry country;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          country.flag,
          style: AccountStyles.text(context, AppTypography.accountDetailsFlag),
        ),
        SizedBox(width: 12.0.wMin),
        Flexible(child: Text(country.callingCode)),
      ],
    ),
  );
}
