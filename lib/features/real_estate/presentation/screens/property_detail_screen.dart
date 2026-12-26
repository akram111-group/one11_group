import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/launcher_utils.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/real_estate_repository.dart';
import '../blocs/property_bookmarks_cubit.dart';
import '../widgets/property_detail_body.dart';
import '../widgets/property_detail_hero.dart';
import '../widgets/property_shared.dart';
import '../widgets/property_styles.dart';

@RoutePage()
class PropertyDetailScreen extends StatelessWidget {
  const PropertyDetailScreen({
    @PathParam('propertyId') required this.propertyId,
    super.key,
  });
  final String propertyId;
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    key: ValueKey(propertyId),
    providers: [
      BlocProvider(
        create: (_) => RequestCubit<PropertyDetail>()
          ..run(() => getIt<RealEstateRepository>().getProperty(propertyId)),
      ),
      BlocProvider(create: (_) => getIt<PropertyBookmarksCubit>()..load()),
    ],
    child: _PropertyView(propertyId: propertyId),
  );
}

class _PropertyView extends StatefulWidget {
  const _PropertyView({required this.propertyId});
  final String propertyId;
  @override
  State<_PropertyView> createState() => _PropertyViewState();
}

class _PropertyViewState extends State<_PropertyView> {
  final _scroll = ScrollController(), _hero = GlobalKey();
  bool _heroVisible = true,
      _sharing = false,
      _contacting = false,
      _openingMap = false;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateBars);
  }

  void _updateBars() {
    final box = _hero.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final visible =
        _scroll.offset <
        box.size.height - MediaQuery.viewPaddingOf(context).top;
    if (visible != _heroVisible) setState(() => _heroVisible = visible);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() => context.read<RequestCubit<PropertyDetail>>().run(
    () => getIt<RealEstateRepository>().getProperty(widget.propertyId),
  );
  void _error() => getIt<NavigationService>().showMessage(
    context.l10n.something_went_wrong_message,
  );
  Future<void> _share(BuildContext anchor, Property p) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await getIt<AppShareUtils>().shareText(
        anchor,
        [
          PropertyStyles.label(context, p.title),
          PropertyStyles.price(context, p),
          PropertyStyles.label(context, p.location),
          if (p.reference != null) p.reference!,
          if (p.canonicalUrl != null) p.canonicalUrl.toString(),
        ].join('\n'),
      );
    } on Exception {
      if (mounted) _error();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _contact(Property p) async {
    if (_contacting) return;
    _contacting = true;
    try {
      await PropertyNavigation.adviser(context, property: p);
    } finally {
      _contacting = false;
    }
  }

  Future<void> _map(Property p) async {
    if (_openingMap) return;
    _openingMap = true;
    try {
      final uri = Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': PropertyStyles.label(context, p.location),
      });
      if (!await getIt<LauncherUtils>().openWebsite(uri) && mounted) _error();
    } on Exception {
      if (mounted) _error();
    } finally {
      _openingMap = false;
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
          RequestCubit<PropertyDetail>,
          RequestState<PropertyDetail>
        >(
          listenWhen: (_, s) =>
              s.status == RequestStatus.failure && s.data != null,
          listener: (context, s) => getIt<NavigationService>().showMessage(
            s.failure!.localizedMessage(context),
          ),
          builder: (context, state) {
            final detail = state.data, p = detail?.property;
            if (p == null && state.status == RequestStatus.failure) {
              return PropertyScaffold(
                key: const ValueKey('property-detail-screen'),
                child: PropertyLoadError(
                  key: const ValueKey('property-detail-scroll'),
                  controller: _scroll,
                  error: state.failure,
                  onRetry: _load,
                ),
              );
            }
            final light = context.theme.brightness == Brightness.light;
            final whiteIcons =
                !light ||
                (p != null &&
                    _heroVisible &&
                    MediaQuery.sizeOf(context).width <= 480);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value:
                  (whiteIcons
                          ? SystemUiOverlayStyle.light
                          : SystemUiOverlayStyle.dark)
                      .copyWith(
                        statusBarColor: context.colors.blackAlpha0,
                        systemNavigationBarColor: context.colors.surface,
                        systemNavigationBarIconBrightness: light
                            ? Brightness.dark
                            : Brightness.light,
                        systemNavigationBarContrastEnforced: false,
                      ),
              child: Scaffold(
                key: const ValueKey('property-detail-screen'),
                backgroundColor: context.colors.surface,
                bottomNavigationBar: p == null
                    ? null
                    : PropertyContactFooter(onPressed: () => _contact(p)),
                body: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        key: const ValueKey('property-detail-scroll'),
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: p == null
                            ? SafeArea(
                                child: Column(
                                  children: [
                                    PropertyHeader(
                                      onBack: () =>
                                          PropertyNavigation.back(context),
                                    ),
                                    const Center(
                                      child:
                                          CircularProgressIndicator.adaptive(),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  BlocBuilder<
                                    PropertyBookmarksCubit,
                                    RequestState<Set<String>>
                                  >(
                                    builder: (context, saved) =>
                                        PropertyDetailHero(
                                          key: _hero,
                                          property: p,
                                          onBack: () =>
                                              PropertyNavigation.back(context),
                                          saved:
                                              saved.data?.contains(p.id) ??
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
                                                    .toggle(p.id),
                                          onShare: _sharing
                                              ? null
                                              : (anchor) => _share(anchor, p),
                                        ),
                                  ),
                                  PropertyDetailBody(
                                    detail: detail!,
                                    onMap: () => _map(p),
                                    onAdviser: () => _contact(p),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
  );
}
