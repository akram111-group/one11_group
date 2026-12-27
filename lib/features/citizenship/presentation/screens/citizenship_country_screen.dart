import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../calculator/domain/entities/calculator_programme.dart';
import '../../domain/entities/citizenship_programme.dart';
import '../blocs/citizenship_country_details/citizenship_country_details_bloc.dart';
import '../widgets/citizenship_actions.dart';
import '../widgets/citizenship_page.dart';
import '../widgets/citizenship_styles.dart';
import '../widgets/country_information.dart';
import '../widgets/country_summary.dart';

@RoutePage()
class CitizenshipCountryScreen extends StatelessWidget {
  const CitizenshipCountryScreen({
    @PathParam('countryId') required this.countryId,
    super.key,
  });
  final String countryId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(countryId),
    create: (_) =>
        getIt<CitizenshipCountryDetailsBloc>()
          ..add(CitizenshipCountryDetailsFetchRequested(countryId: countryId)),
    child: _CountryView(countryId: countryId),
  );
}

class _CountryView extends StatefulWidget {
  const _CountryView({required this.countryId});
  final String countryId;
  @override
  State<_CountryView> createState() => _CountryViewState();
}

class _CountryViewState extends State<_CountryView> {
  final _scroll = ScrollController();
  final _positions = <CitizenshipTab, double>{};
  CitizenshipTab _tab = CitizenshipTab.overview;
  bool _opening = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final bloc = context.read<CitizenshipCountryDetailsBloc>();
    final completed = bloc.stream
        .where(
          (state) =>
              state is CitizenshipCountryDetailsSuccessful ||
              state is CitizenshipCountryDetailsFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(
      CitizenshipCountryDetailsFetchRequested(countryId: widget.countryId),
    );
    await completed;
  }

  Future<void> _back() async {
    final router = context.router.root;
    if (router.canPop()) {
      await router.maybePop();
    } else {
      await router.replace(const CitizenshipRoute());
    }
  }

  void _select(CitizenshipTab value) {
    if (value == _tab) return;
    if (_scroll.hasClients) _positions[_tab] = _scroll.offset;
    setState(() => _tab = value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(
          (_positions[value] ?? 0).clamp(0, _scroll.position.maxScrollExtent),
        );
      }
    });
  }

  Future<void> _open(Future<void> Function() action) async {
    if (_opening) return;
    _opening = true;
    try {
      await action();
    } finally {
      _opening = false;
    }
  }

  Future<void> _estimate(CitizenshipCountry country) => _open(
    () => country.content != null
        ? context.router.root.push(CalculatorRoute())
        : context.router.root.push(
            CalculatorApplicantRoute(
              programme: CalculatorProgramme(
                id: country.id,
                name: country.name.english,
                arabicName: country.name.arabic,
                category: CalculatorProgrammeCategory.citizenship,
                minimumInvestment: country.minimumInvestment,
                currency: 'USD',
                image: country.image,
              ),
            ),
          ),
  );
  @override
  Widget build(BuildContext context) =>
      BlocConsumer<
        CitizenshipCountryDetailsBloc,
        CitizenshipCountryDetailsState
      >(
        listenWhen: (_, state) =>
            state is CitizenshipCountryDetailsFailure && state.data != null,
        listener: (context, state) => getIt<NavigationService>().showMessage(
          state.failure!.localizedMessage(context),
        ),
        builder: (context, state) {
          final detail = state.data;
          final country = detail?.country;
          final info = detail?.information;
          return CitizenshipPage(
            key: const ValueKey('citizenship-country-screen'),
            controller: _scroll,
            onBack: _back,
            onRefresh: _load,
            country: true,
            image:
                country?.image ??
                (state is CitizenshipCountryDetailsLoading
                    ? state.preview?.image
                    : null),
            onSupport: country == null
                ? null
                : () => _open(
                    () => CitizenshipActions.adviser(context, country: country),
                  ),
            footer: country == null
                ? null
                : CitizenshipFooter(
                    label: context.l10n.citizenship_start_application,
                    icon: CitizenshipStyles.actions(_tab).$3,
                    onPressed: () => _open(
                      () => CitizenshipActions.application(context, country),
                    ),
                  ),
            body: country == null
                ? state is CitizenshipCountryDetailsFailure
                      ? BaseErrorWidget(failure: state.failure, onRetry: _load)
                      : Padding(
                          padding: EdgeInsets.all(24.0.wMin),
                          child: const Center(
                            child: CircularProgressIndicator.adaptive(),
                          ),
                        )
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      24.0.wMin,
                      20.0.hMax,
                      24.0.wMin,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CountrySummary(country: country),
                        SizedBox(height: 20.0.hMax),
                        CountryTabs(
                          selected: _tab,
                          onChanged: _select,
                          showDetails: country.content != null,
                        ),
                        SizedBox(height: 20.0.hMax),
                        if (country.content case final ProgrammeContent content)
                          _ProgrammeContentView(content: content, tab: _tab)
                        else if (info == null)
                          BaseEmptyWidget(
                            message: context.l10n.citizenship_details_pending,
                          )
                        else
                          switch (_tab) {
                            CitizenshipTab.overview => CountryOverviewBody(
                              information: info,
                            ),
                            CitizenshipTab.steps => CountrySteps(
                              steps: info.steps,
                            ),
                            CitizenshipTab.documents => CountryDocuments(
                              documents: info.documents,
                            ),
                          },
                        SizedBox(height: 32.0.hMax),
                        BeforeYouApply(
                          tab: _tab,
                          onQualify: () => _open(
                            () => CitizenshipActions.qualify(
                              context,
                              country: country,
                            ),
                          ),
                          onEstimate: () => _estimate(country),
                        ),
                      ],
                    ),
                  ),
          );
        },
      );
}

class _ProgrammeContentView extends StatelessWidget {
  const _ProgrammeContentView({required this.content, required this.tab});
  final ProgrammeContent content;
  final CitizenshipTab tab;
  @override
  Widget build(BuildContext context) {
    final text = CitizenshipStyles.label(context, switch (tab) {
      CitizenshipTab.overview => content.intro,
      CitizenshipTab.steps => content.details,
      CitizenshipTab.documents => content.documents,
    });
    if (text.isEmpty) {
      return BaseEmptyWidget(message: context.l10n.citizenship_details_pending);
    }
    return SelectableText(text, style: context.bodyLarge);
  }
}
