import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'property_styles.dart';

class PropertyCountryField extends StatelessWidget {
  const PropertyCountryField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged, onSubmitted;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14.wMin),
      borderSide: BorderSide.none,
    );
    return TextField(
      key: const ValueKey('property-country-field'),
      controller: controller,
      focusNode: focusNode,
      autocorrect: false,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.go,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: (_) => focusNode.unfocus(),
      style: PropertyStyles.text(context, AppTypography.servicesSearch),
      decoration: InputDecoration(
        hintText: context.l10n.property_enter_country,
        hintStyle: PropertyStyles.text(
          context,
          AppTypography.servicesSearch,
          color: PropertyStyles.muted(context),
        ),
        filled: true,
        fillColor: context.colors.accountCardSurface,
        constraints: BoxConstraints(minHeight: 56.hMax),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16.wMin,
          vertical: 14.hMax,
        ),
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: context.colors.gold500, width: 1.5),
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                onPressed: () {
                  controller.clear();
                  onChanged('');
                  focusNode.requestFocus();
                },
                icon: const Icon(Icons.close, size: 18),
              ),
      ),
    );
  }
}
