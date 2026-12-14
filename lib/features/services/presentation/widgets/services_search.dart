import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'services_styles.dart';

class ServicesSearch extends StatelessWidget {
  const ServicesSearch({required this.control, super.key});
  final FormControl<String> control;
  @override
  Widget build(BuildContext context) => ReactiveValueListenableBuilder<String>(
    formControl: control,
    builder: (context, field, _) {
      final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.0.r),
        borderSide: BorderSide(color: context.colors.blackAlpha0, width: 1.5),
      );
      return BaseReactiveTextField(
        key: const ValueKey('services-search'),
        control: control,
        label: context.l10n.services_search,
        textStyle: ServicesStyles.text(context, AppTypography.servicesSearch),
        textInputAction: TextInputAction.search,
        onSubmitted: () => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(
          hintText: context.l10n.services_search,
          hintStyle: ServicesStyles.text(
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
            child: ServicesStyles.searchIcon(context),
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
