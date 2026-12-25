import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/citizenship_programme.dart';
import '../../domain/repositories/citizenship_repository.dart';
import 'citizenship_page.dart';
import 'citizenship_styles.dart';

class CountryPickerChoice {
  const CountryPickerChoice.country(this.country) : qualification = false;
  const CountryPickerChoice.qualification()
    : country = null,
      qualification = true;
  final CitizenshipCountry? country;
  final bool qualification;
}

abstract final class CitizenshipCountryPicker {
  static Future<CountryPickerChoice?> show(BuildContext context) =>
      BaseSheet.show<CountryPickerChoice>(
        context,
        useRootNavigator: true,
        showDragHandle: false,
        padding: EdgeInsets.fromLTRB(
          24.0.wMin,
          20.0.hMax,
          24.0.wMin,
          16.0.hMax,
        ),
        builder: (_) => BlocProvider(
          create: (_) =>
              RequestCubit<List<CitizenshipCountry>>()
                ..run(getIt<CitizenshipRepository>().getCountries),
          child: const _CountryPicker(),
        ),
      );
}

class _CountryPicker extends StatefulWidget {
  const _CountryPicker();
  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
  final _query = TextEditingController();
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('citizenship-country-picker'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.citizenship_choose_country,
              style: CitizenshipStyles.text(
                context,
                AppTypography.citizenshipSheetHeading,
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('citizenship-picker-close'),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: EdgeInsets.zero,
            icon: Container(
              width: 36.0.wMin,
              height: 36.0.wMin,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.accountCardSurface,
              ),
              alignment: Alignment.center,
              child: CitizenshipStyles.icon(
                Assets.icons.svg.citizenship.close,
                size: 16,
                color: context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: 4.0.hMax),
      Text(
        context.l10n.citizenship_choose_description,
        style: CitizenshipStyles.text(
          context,
          AppTypography.citizenshipSupporting,
          color: context.colors.accountSupportingText,
        ),
      ),
      SizedBox(height: 16.0.hMax),
      SelectionSearchField(
        controller: _query,
        onChanged: (_) => setState(() {}),
      ),
      SizedBox(height: 12.0.hMax),
      BlocBuilder<
        RequestCubit<List<CitizenshipCountry>>,
        RequestState<List<CitizenshipCountry>>
      >(
        builder: (context, state) {
          if (state.status == RequestStatus.failure) {
            return BaseErrorWidget(
              failure: state.failure,
              onRetry: () => context
                  .read<RequestCubit<List<CitizenshipCountry>>>()
                  .run(getIt<CitizenshipRepository>().getCountries),
            );
          }
          final countries = state.data;
          if (countries == null) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }
          if (countries.isEmpty) {
            return BaseEmptyWidget(
              message: context.l10n.citizenship_details_pending,
            );
          }
          final visible = countries
              .where(
                (country) => SelectionSearch.matches(_query.text, [
                  country.id,
                  country.name.english,
                  country.name.arabic,
                ]),
              )
              .toList();
          if (visible.isEmpty) {
            return BaseEmptyWidget(message: context.l10n.selection_no_results);
          }
          return Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0) SizedBox(height: 10.0.hMax),
                _CountryChoice(country: visible[i]),
              ],
            ],
          );
        },
      ),
      SizedBox(height: 12.0.hMax),
      InkWell(
        key: const ValueKey('citizenship-country-help'),
        onTap: () => Navigator.of(
          context,
        ).pop(const CountryPickerChoice.qualification()),
        borderRadius: BorderRadius.circular(16.0.wMin),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12.0.hMax),
          child: Row(
            children: [
              Container(
                width: 44.0.wMin,
                height: 44.0.wMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.warningContainer,
                  borderRadius: BorderRadius.circular(12.0.wMin),
                ),
                child: CitizenshipStyles.icon(
                  Assets.icons.svg.citizenship.countryHelp,
                  size: 24,
                  color: context.colors.onSurface,
                ),
              ),
              SizedBox(width: 14.0.wMin),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.citizenship_not_sure,
                      style: CitizenshipStyles.text(
                        context,
                        AppTypography.citizenshipInvestmentTitle,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      context.l10n.citizenship_qualification_hint,
                      style: CitizenshipStyles.text(
                        context,
                        AppTypography.paymentsMetadata,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _CountryChoice extends StatelessWidget {
  const _CountryChoice({required this.country});
  final CitizenshipCountry country;
  SvgGenImage get _arrow {
    final a = Assets.icons.svg.citizenship;
    return switch (country.id) {
      'antigua-barbuda' => a.antiguaChevron,
      'dominica' => a.dominicaChevron,
      'st-kitts-nevis' => a.stKittsChevron,
      'turkiye' => a.turkiyeChevron,
      'egypt' => a.egyptChevron,
      _ => a.antiguaChevron,
    };
  }

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.accountCardSurface,
    borderRadius: BorderRadius.circular(16.0.wMin),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('citizenship-country-${country.id}'),
      onTap: () =>
          Navigator.of(context).pop(CountryPickerChoice.country(country)),
      child: Padding(
        padding: EdgeInsets.all(12.0.wMin),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12.0.wMin),
              child: SizedBox.square(
                dimension: 56.0.wMin,
                child: CitizenshipImage(image: country.image),
              ),
            ),
            SizedBox(width: 14.0.wMin),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${country.flag} ${CitizenshipStyles.label(context, country.name)}',
                    style: CitizenshipStyles.text(
                      context,
                      AppTypography.citizenshipCountry,
                    ),
                  ),
                  if (country.hasMetrics)
                    Text(
                      '${context.l10n.citizenship_from_amount(CitizenshipStyles.number(context, country.minimumInvestment!))} · ${CitizenshipStyles.label(context, country.timeline!)} · ${context.l10n.citizenship_visa_free_summary(CitizenshipStyles.number(context, country.visaFreeCountries!))}',
                      style: CitizenshipStyles.text(
                        context,
                        AppTypography.paymentsMetadata,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: 8.0.wMin),
            CitizenshipStyles.icon(
              _arrow,
              size: 16,
              color: context.colors.accountSupportingText,
              directional: true,
            ),
          ],
        ),
      ),
    ),
  );
}
