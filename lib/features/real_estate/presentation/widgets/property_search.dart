import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'property_styles.dart';

class PropertySearch extends StatelessWidget {
  const PropertySearch({required this.control, super.key});
  final FormControl<String> control;
  @override
  Widget build(BuildContext context) => ReactiveValueListenableBuilder<String>(
    formControl: control,
    builder: (context, field, _) {
      final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0.wMin),
        borderSide: BorderSide(color: context.colors.blackAlpha0, width: 1.5),
      );
      return BaseReactiveTextField(
        key: const ValueKey('property-search'),
        control: control,
        label: context.l10n.property_search,
        textStyle: PropertyStyles.text(context, AppTypography.servicesSearch),
        textInputAction: TextInputAction.search,
        onSubmitted: () => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(
          hintText: context.l10n.property_search,
          hintStyle: PropertyStyles.text(
            context,
            AppTypography.servicesSearch,
            color: context.colors.accountSupportingText,
          ),
          filled: true,
          fillColor: context.colors.accountCardSurface,
          constraints: BoxConstraints(minHeight: 56.0.hMax),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16.0.wMin,
            vertical: 14.0.hMax,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: context.colors.gold500, width: 1.5),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: 48.0.wMin),
          prefixIcon: Padding(
            padding: EdgeInsetsDirectional.only(
              start: 16.0.wMin,
              end: 12.0.wMin,
            ),
            child: PropertyStyles.icon(
              context,
              'search',
              color: context.colors.accountSupportingText,
            ),
          ),
          suffixIcon: field.value?.isNotEmpty == true
              ? IconButton(
                  tooltip: context.l10n.home_clear_search,
                  onPressed: () => control.updateValue(''),
                  icon: const Icon(Icons.close),
                )
              : null,
        ),
      );
    },
  );
}
