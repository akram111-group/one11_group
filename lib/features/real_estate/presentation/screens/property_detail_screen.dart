import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/launcher_utils.dart';
import '../../../../injection.dart';
import '../../domain/entities/property.dart';
import '../blocs/property_bookmarks/property_bookmarks_bloc.dart';
import '../blocs/property_details/property_details_bloc.dart';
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
        create: (_) =>
            getIt<PropertyDetailsBloc>()
              ..add(PropertyDetailsFetchRequested(propertyId: propertyId)),
      ),
      BlocProvider(
        create: (_) =>
            getIt<PropertyBookmarksBloc>()..add(PropertyBookmarksRequested()),
      ),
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

  Future<void> _load() async {
    final bloc = context.read<PropertyDetailsBloc>();
    final completed = bloc.stream
        .where(
          (state) =>
              state is PropertyDetailsSuccessful ||
              state is PropertyDetailsFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(PropertyDetailsFetchRequested(propertyId: widget.propertyId));
    await completed;
  }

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
  ) => BlocListener<PropertyBookmarksBloc, PropertyBookmarksState>(
    listenWhen: (_, s) => s is PropertyBookmarksFailure,
    listener: (context, s) => getIt<NavigationService>().showMessage(
      s.failure!.localizedMessage(context),
    ),
    child: BlocConsumer<PropertyDetailsBloc, PropertyDetailsState>(
      listenWhen: (_, s) => s is PropertyDetailsFailure && s.data != null,
      listener: (context, s) => getIt<NavigationService>().showMessage(
        s.failure!.localizedMessage(context),
      ),
      builder: (context, state) {
        final detail = state.data;
        final p =
            detail?.property ??
            (state is PropertyDetailsLoading ? state.preview : null);
        if (p == null && state is PropertyDetailsFailure) {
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
            bottomNavigationBar: p == null || detail == null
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
                                  child: CircularProgressIndicator.adaptive(),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              BlocBuilder<
                                PropertyBookmarksBloc,
                                PropertyBookmarksState
                              >(
                                builder: (context, saved) => PropertyDetailHero(
                                  key: _hero,
                                  property: p,
                                  onBack: () =>
                                      PropertyNavigation.back(context),
                                  saved: saved.data?.contains(p.id) ?? false,
                                  onSave:
                                      detail == null ||
                                          saved is PropertyBookmarksLoading
                                      ? null
                                      : saved.data == null
                                      ? () => context
                                            .read<PropertyBookmarksBloc>()
                                            .add(PropertyBookmarksRequested())
                                      : () => context
                                            .read<PropertyBookmarksBloc>()
                                            .add(
                                              PropertyBookmarksToggleRequested(
                                                p.id,
                                              ),
                                            ),
                                  onShare: detail == null || _sharing
                                      ? null
                                      : (anchor) => _share(anchor, p),
                                ),
                              ),
                              if (detail == null)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: CircularProgressIndicator.adaptive(),
                                  ),
                                )
                              else
                                PropertyDetailBody(
                                  detail: detail,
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
