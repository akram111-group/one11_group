import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/image_feed.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/property.dart';
import '../blocs/property_listing/property_listing_bloc.dart';
import '../widgets/property_card.dart';
import '../widgets/property_filters.dart';
import '../widgets/property_empty_state.dart';
import '../widgets/property_shared.dart';
import '../widgets/property_styles.dart';

@RoutePage()
class PropertyListingScreen extends StatelessWidget {
  const PropertyListingScreen({
    @PathParam('countryId') required this.countryId,
    super.key,
  });
  final String countryId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(countryId),
    create: (_) =>
        getIt<PropertyListingBloc>()
          ..add(PropertyListingFetchRequested(countryId: countryId)),
    child: _ListingView(countryId: countryId),
  );
}

class _ListingView extends StatefulWidget {
  const _ListingView({required this.countryId});
  final String countryId;
  @override
  State<_ListingView> createState() => _ListingViewState();
}

class _ListingViewState extends State<_ListingView> {
  final _scroll = ScrollController();
  PropertyFilter _filter = PropertyFilter.all;
  bool _opening = false, _filtering = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final bloc = context.read<PropertyListingBloc>();
    final completed = bloc.stream
        .where(
          (state) =>
              state is PropertyListingSuccessful ||
              state is PropertyListingFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(PropertyListingFetchRequested(countryId: widget.countryId));
    await completed;
  }

  void _select(PropertyFilter value) {
    setState(() => _filter = value);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _filters() async {
    if (_filtering) return;
    _filtering = true;
    try {
      final value = await PropertyFilters.show(context, _filter);
      if (mounted && value != null) _select(value);
    } finally {
      _filtering = false;
    }
  }

  Future<void> _chooseCountry() async {
    final router = context.router.root;
    if (router.canPop()) {
      await router.maybePop(true);
    } else {
      await router.replace(const RealEstateRoute());
    }
  }

  Future<void> _open(Property p) async {
    if (_opening) return;
    _opening = true;
    try {
      await context.router.root.push(PropertyDetailRoute(propertyId: p.id));
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PropertyListingBloc, PropertyListingState>(
    listenWhen: (_, s) => s is PropertyListingFailure && s.data != null,
    listener: (context, s) => getIt<NavigationService>().showMessage(
      s.failure!.localizedMessage(context),
    ),
    builder: (context, state) {
      final data = state.data;
      final all = data?.properties ?? const <Property>[];
      final properties = _filter == PropertyFilter.all
          ? all
          : all.where((p) => p.matches(_filter)).toList(growable: false);
      final count = context.l10n.property_count(properties.length);
      if (data == null && state is PropertyListingFailure) {
        return PropertyScaffold(
          key: const ValueKey('property-listing-screen'),
          child: PropertyLoadError(
            key: const ValueKey('property-listing-scroll'),
            controller: _scroll,
            error: state.failure,
            onRetry: _load,
          ),
        );
      }
      return PropertyScaffold(
        key: const ValueKey('property-listing-screen'),
        child: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(0),
            key: const ValueKey('property-listing-scroll'),
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PropertyHeader(
                      onBack: () => PropertyNavigation.back(context),
                      trailing: data == null || all.isEmpty
                          ? null
                          : TextButton(
                              key: const ValueKey('property-filters-button'),
                              onPressed: _filters,
                              style: TextButton.styleFrom(
                                backgroundColor:
                                    context.colors.accountCardSurface,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.0.wMin,
                                  vertical: 8.0.hMax,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PropertyStyles.icon(
                                    context,
                                    'filters',
                                    size: 15,
                                    color: context.colors.onSurface,
                                  ),
                                  SizedBox(width: 6.0.wMin),
                                  Text(
                                    context.l10n.property_filters,
                                    style: PropertyStyles.text(
                                      context,
                                      AppTypography.propertyFilter,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    if (data == null)
                      Padding(
                        padding: EdgeInsets.all(24.0.wMin),
                        child: const Center(
                          child: CircularProgressIndicator.adaptive(),
                        ),
                      )
                    else ...[
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24.0.wMin,
                          16.0.hMax,
                          24.0.wMin,
                          10.0.hMax,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${data.country.flag} ${PropertyStyles.label(context, data.country.name)}',
                              style: PropertyStyles.text(
                                context,
                                AppTypography.propertyTitle,
                              ),
                            ),
                            if (all.isNotEmpty) ...[
                              SizedBox(height: 4.0.hMax),
                              Text(
                                data.country.programme.english.isEmpty
                                    ? count
                                    : context.l10n.property_listing_summary(
                                        count,
                                        PropertyStyles.label(
                                          context,
                                          data.country.programme,
                                        ),
                                      ),
                                style: PropertyStyles.text(
                                  context,
                                  AppTypography.propertySupporting.copyWith(
                                    fontSize:
                                        AppTypography.propertyFilter.fontSize,
                                  ),
                                  color: PropertyStyles.muted(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (all.isNotEmpty)
                        PropertyFilters(selected: _filter, onChanged: _select),
                    ],
                  ],
                ),
              ),
              if (data != null && all.isEmpty)
                PropertyEmptyState(
                  title: context.l10n.property_empty_title,
                  description: context.l10n.property_empty_country,
                  actionLabel: context.l10n.property_change_country,
                  onAction: _chooseCountry,
                  onAdvisor: () => PropertyNavigation.adviser(context),
                )
              else if (data != null && properties.isEmpty)
                PropertyEmptyState(
                  title: context.l10n.property_empty_filter_title,
                  description: context.l10n.property_empty_filter,
                  actionLabel: context.l10n.property_show_all,
                  onAction: () => _select(PropertyFilter.all),
                )
              else if (data != null)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    24.0.wMin,
                    10.0.hMax,
                    24.0.wMin,
                    40.0.hMax,
                  ),
                  sliver: ImageFeed(
                    imagesForRow: (i) => properties[i].images.take(1),
                    itemCount: properties.length,
                    itemBuilder: (context, i) {
                      final property = properties[i];
                      return Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 12.0.hMax),
                        child: PropertyCard(
                          key: ValueKey(property.id),
                          property: property,
                          onOpen: () => _open(property),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
