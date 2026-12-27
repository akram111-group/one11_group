import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/image_feed.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../blocs/property_countries/property_countries_bloc.dart';
import '../ui-models/property_search_input.dart';
import '../widgets/property_country_card.dart';
import '../widgets/property_search.dart';
import '../widgets/property_shared.dart';
import '../widgets/property_styles.dart';

@RoutePage()
class RealEstateScreen extends StatelessWidget {
  const RealEstateScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<PropertyCountriesBloc>()
          ..add(const PropertyCountriesFetchRequested()),
    child: PropertySearchInputFormBuilder(
      model: const PropertySearchInput(),
      builder: (context, form, _) => _CountriesView(form: form),
    ),
  );
}

class _CountriesView extends StatefulWidget {
  const _CountriesView({required this.form});
  final PropertySearchInputForm form;
  @override
  State<_CountriesView> createState() => _CountriesViewState();
}

class _CountriesViewState extends State<_CountriesView> {
  final _scroll = ScrollController();
  bool _opening = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final bloc = context.read<PropertyCountriesBloc>();
    final completed = bloc.stream
        .where(
          (state) =>
              state is PropertyCountriesSuccessful ||
              state is PropertyCountriesFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(const PropertyCountriesFetchRequested());
    await completed;
  }

  Future<void> _open(Future<void> Function() action) async {
    if (_opening) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _opening = true;
    try {
      await action();
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PropertyCountriesBloc, PropertyCountriesState>(
    listenWhen: (_, s) => s is PropertyCountriesFailure && s.data != null,
    listener: (context, s) => getIt<NavigationService>().showMessage(
      s.failure!.localizedMessage(context),
    ),
    builder: (context, state) => PropertyScaffold(
      key: const ValueKey('real-estate-screen'),
      child: ReactiveValueListenableBuilder<String>(
        formControl: widget.form.queryControl,
        builder: (context, control, _) {
          final countries = state.data
              ?.where((c) => c.matches(control.value ?? ''))
              .toList();
          final header = PropertyHeader(
            onBack: () async {
              final router = context.router.root;
              if (router.canPop()) {
                await router.maybePop();
              } else {
                await router.replace(const HomeRoute());
              }
            },
          );
          if (countries == null && state is PropertyCountriesFailure) {
            return PropertyLoadError(
              key: const ValueKey('property-countries-scroll'),
              controller: _scroll,
              header: header,
              error: state.failure,
              onRetry: _load,
            );
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(
              key: const ValueKey('property-countries-scroll'),
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              scrollCacheExtent: const ScrollCacheExtent.pixels(0),
              slivers: [
                SliverToBoxAdapter(child: header),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      24.0.wMin,
                      24.0.hMax,
                      24.0.wMin,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.property_title,
                          style: PropertyStyles.text(
                            context,
                            AppTypography.propertyTitle,
                          ),
                        ),
                        SizedBox(height: 8.0.hMax),
                        Text(
                          context.l10n.property_description,
                          style: PropertyStyles.text(
                            context,
                            AppTypography.propertyDescription,
                            color: context.colors.secondaryText,
                          ),
                        ),
                        SizedBox(height: 20.0.hMax),
                        PropertySearch(control: widget.form.queryControl),
                        SizedBox(height: 28.0.hMax),
                        Text(
                          context.l10n.property_browse,
                          style: PropertyStyles.text(
                            context,
                            AppTypography.propertySection,
                          ),
                        ),
                        SizedBox(height: 12.0.hMax),
                        if (countries == null)
                          const Center(
                            child: CircularProgressIndicator.adaptive(),
                          )
                        else if (countries.isEmpty)
                          BaseEmptyWidget(
                            message: context.l10n.property_no_countries,
                            action: TextButton(
                              onPressed: () =>
                                  widget.form.queryControl.updateValue(''),
                              child: Text(context.l10n.home_clear_search),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (countries != null && countries.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 24.0.wMin),
                    sliver: ImageFeed(
                      itemCount: countries.length,
                      imagesForRow: (i) => [countries[i].image],
                      itemBuilder: (context, i) => Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 8.0.hMax),
                        child: PropertyCountryCard(
                          country: countries[i],
                          onPressed: () => _open(
                            () => context.router.root.push(
                              PropertyListingRoute(countryId: countries[i].id),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      24.0.wMin,
                      28.0.hMax,
                      24.0.wMin,
                      36.0.hMax,
                    ),
                    child: PropertyAdvisorCard(
                      onPressed: () =>
                          _open(() => PropertyNavigation.adviser(context)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
