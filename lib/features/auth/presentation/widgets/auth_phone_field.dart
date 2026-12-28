import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import '../../domain/entities/dialing_country.dart';
import 'auth_styles.dart';

class AuthPhoneField extends StatelessWidget {
  const AuthPhoneField({
    required this.countryControl,
    required this.phoneControl,
    required this.phoneFieldKey,
    this.phoneIcon,
    this.hintColor,
    this.chevronIcon,
    this.maxLength = 15,
    super.key,
  });
  final FormControl<DialingCountry> countryControl;
  final FormControl<String> phoneControl;
  final Key phoneFieldKey;
  final SvgGenImage? phoneIcon;
  final Color? hintColor;
  final SvgGenImage? chevronIcon;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.auth;
    final inputStyle = AuthStyles.text(context, AppTypography.input);
    final country = Semantics(
      label: context.l10n.country_calling_code,
      child: BaseReactiveDropDown<DialingCountry>(
        control: countryControl,
        label: context.l10n.country_calling_code,
        searchTerms: (item) => item?.searchTerms ?? [],
        optionLabel: (item) => item == null
            ? ''
            : '${item.flag} ${item.label(Directionality.of(context) == TextDirection.rtl)}',
        textStyle: AuthStyles.text(context, AppTypography.phonePrefix),
        decoration: AuthStyles.field(context).copyWith(
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16.0.wMin,
            vertical: 14.0.hMax,
          ),
        ),
        icon: AuthAssetIcon(asset: chevronIcon ?? assets.chevronDown, size: 14),
        iconSize: 14.0.wMin,
        selectedItemBuilder: (context) => [
          for (final item in DialingCountry.values)
            _CountryValue(country: item),
        ],
        items: [
          for (final item in DialingCountry.values)
            DropdownMenuItem(
              value: item,
              child: _CountryValue(country: item),
            ),
        ],
      ),
    );
    final phone = BaseReactiveTextField(
      key: phoneFieldKey,
      control: phoneControl,
      label: context.l10n.mobile_number,
      textStyle: inputStyle,
      decoration: AuthStyles.field(
        context,
        hint: context.l10n.mobile_number,
        hintColor: hintColor,
        icon: phoneIcon ?? assets.phone,
      ),
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [
        const LatinDigitsInputFormatter(),
        FilteringTextInputFormatter.digitsOnly,
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      ],
      autocorrect: false,
      enableSuggestions: false,
      textDirection: TextDirection.ltr,
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackFields =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(16) > 20;
          if (stackFields) {
            return Column(
              children: [
                country,
                SizedBox(height: 8.0.hMax),
                phone,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 130.0.wMin, child: country),
              SizedBox(width: 8.0.wMin),
              Expanded(child: phone),
            ],
          );
        },
      ),
    );
  }
}

class _CountryValue extends StatelessWidget {
  const _CountryValue({required this.country});

  final DialingCountry country;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          country.flag,
          style: AuthStyles.text(context, AppTypography.countryFlag).copyWith(
            fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji'],
          ),
        ),
        SizedBox(width: 12.0.wMin),
        Flexible(
          child: Text(
            country.callingCode,
            style: AuthStyles.text(context, AppTypography.phonePrefix),
          ),
        ),
      ],
    ),
  );
}
