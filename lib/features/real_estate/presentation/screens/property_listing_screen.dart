import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/real_estate_repository.dart';
import '../blocs/property_bookmarks_cubit.dart';
import '../widgets/property_card.dart';
import '../widgets/property_filters.dart';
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
  Widget build(BuildContext context) => MultiBlocProvider(
    key: ValueKey(countryId),
    providers: [
      BlocProvider(
        create: (_) => RequestCubit<PropertyCatalogue>()
          ..run(() => getIt<RealEstateRepository>().getProperties(countryId)),
      ),
      BlocProvider(create: (_) => getIt<PropertyBookmarksCubit>()..load()),
    ],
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

  Future<void> _load() => context.read<RequestCubit<PropertyCatalogue>>().run(
    () => getIt<RealEstateRepository>().getProperties(widget.countryId),
  );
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

  Future<void> _open(Property p) async {
    if (_opening) return;
    _opening = true;
    try {
      await context.router.root.push(PropertyDetailRoute(propertyId: p.id));
      if (mounted) await context.read<PropertyBookmarksCubit>().load();
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<PropertyBookmarksCubit, RequestState<Set<String>>>(
    listenWhen: (_, s) => s.status == RequestStatus.failure,
    listener: (context, s) => getIt<NavigationService>().showMessage(
      s.failure!.localizedMessage(context),
    ),
    child:
        BlocConsumer<
          RequestCubit<PropertyCatalogue>,
          RequestState<PropertyCatalogue>
        >(
          listenWhen: (_, s) =>
              s.status == RequestStatus.failure && s.data != null,
          listener: (context, s) => getIt<NavigationService>().showMessage(
            s.failure!.localizedMessage(context),
          ),
          builder: (context, state) {
            final data = state.data,
                properties = data?.properties
                    .where((p) => p.matches(_filter))
                    .toList();
            if (data == null && state.status == RequestStatus.failure) {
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
                child: SingleChildScrollView(
                  key: const ValueKey('property-listing-scroll'),
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PropertyHeader(
                        onBack: () => PropertyNavigation.back(context),
                        trailing: data == null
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
                              SizedBox(height: 4.0.hMax),
                              Text(
                                data.country.programme.english.isEmpty
                                    ? '${context.l10n.property_total_label} · ${PropertyStyles.number(context, properties!.length)}'
                                    : context.l10n.property_listing_summary(
                                        PropertyStyles.number(
                                          context,
                                          properties!.length,
                                        ),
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
                                  color: context.colors.accountSupportingText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PropertyFilters(selected: _filter, onChanged: _select),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            24.0.wMin,
                            10.0.hMax,
                            24.0.wMin,
                            40.0.hMax,
                          ),
                          child:
                              BlocBuilder<
                                PropertyBookmarksCubit,
                                RequestState<Set<String>>
                              >(
                                builder: (context, saved) => Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (properties.isEmpty)
                                      BaseEmptyWidget(
                                        message:
                                            context.l10n.property_no_properties,
                                        action: _filter == PropertyFilter.all
                                            ? TextButton(
                                                onPressed: () =>
                                                    PropertyNavigation.adviser(
                                                      context,
                                                    ),
                                                child: Text(
                                                  context.l10n.property_contact,
                                                ),
                                              )
                                            : TextButton(
                                                onPressed: () =>
                                                    _select(PropertyFilter.all),
                                                child: Text(
                                                  context.l10n.property_all,
                                                ),
                                              ),
                                      )
                                    else
                                      for (
                                        var i = 0;
                                        i < properties.length;
                                        i++
                                      )
                                        Padding(
                                          padding: EdgeInsets.only(
                                            top: i == 0 ? 0 : 12.0.hMax,
                                          ),
                                          child: PropertyCard(
                                            property: properties[i],
                                            onOpen: () => _open(properties[i]),
                                            saved:
                                                saved.data?.contains(
                                                  properties[i].id,
                                                ) ??
                                                false,
                                            onSave:
                                                saved.status ==
                                                    RequestStatus.loading
                                                ? null
                                                : saved.data == null
                                                ? () => context
                                                      .read<
                                                        PropertyBookmarksCubit
                                                      >()
                                                      .load()
                                                : () => context
                                                      .read<
                                                        PropertyBookmarksCubit
                                                      >()
                                                      .toggle(properties[i].id),
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
  );
}
