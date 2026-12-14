import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'payments_styles.dart';
import '../../domain/entities/invoice.dart';

class PaymentsSearch extends StatelessWidget {
  const PaymentsSearch({required this.control, super.key});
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
        key: const ValueKey('payments-search'),
        control: control,
        label: context.l10n.payments_search,
        textStyle: PaymentsStyles.text(context, AppTypography.servicesSearch),
        textInputAction: TextInputAction.search,
        onSubmitted: () => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(
          hintText: context.l10n.payments_search,
          hintStyle: PaymentsStyles.text(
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
            child: PaymentsStyles.icon(
              context,
              Assets.icons.svg.payments.search,
              size: 20,
            ),
          ),
          suffixIcon: field.value?.isNotEmpty == true
              ? IconButton(
                  key: const ValueKey('payments-clear-search'),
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

class PaymentsFilters extends StatelessWidget {
  const PaymentsFilters({
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final InvoiceStatus? selected;
  final ValueChanged<InvoiceStatus?> onSelected;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 24.0.wMin),
    child: Row(
      children: [
        for (final status in <InvoiceStatus?>[null, ...InvoiceStatus.values])
          Padding(
            padding: EdgeInsetsDirectional.only(end: 8.0.wMin),
            child: Semantics(
              button: true,
              selected: status == selected,
              child: InkWell(
                key: ValueKey('payments-filter-${status?.name ?? 'all'}'),
                onTap: () => onSelected(status),
                borderRadius: BorderRadius.circular(100),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 48.0.hMax),
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.0.wMin,
                        vertical: 8.0.hMax,
                      ),
                      decoration: BoxDecoration(
                        color: status == selected
                            ? context.colors.gold500
                            : context.colors.accountCardSurface,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        status == null
                            ? context.l10n.applications_all
                            : PaymentsStyles.status(context, status),
                        style: PaymentsStyles.text(
                          context,
                          AppTypography.servicesFilter,
                          color: status == selected
                              ? context.colors.brown950
                              : context.colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
