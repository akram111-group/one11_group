import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/service_catalogue.dart';
import '../blocs/services_cubit.dart';
import '../ui-models/services_search_input.dart';
import '../widgets/service_catalogue_grid.dart';
import '../widgets/services_filters.dart';
import '../widgets/services_search.dart';
import '../widgets/services_styles.dart';

@RoutePage()
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ServicesCubit>()..load(),
    child: ServicesSearchInputFormBuilder(
      model: const ServicesSearchInput(),
      builder: (context, form, child) => _ServicesView(form: form),
    ),
  );
}

class _ServicesView extends StatefulWidget {
  const _ServicesView({required this.form});
  final ServicesSearchInputForm form;
  @override
  State<_ServicesView> createState() => _ServicesViewState();
}

class _ServicesViewState extends State<_ServicesView> {
  final _scroll = ScrollController();
  ServiceCategory? _category;
  bool _openingService = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _selectCategory(ServiceCategory? category) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _category = category);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _reset() {
    widget.form.queryControl.updateValue('');
    _selectCategory(null);
  }

  Future<void> _open(CatalogueService service) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_openingService) return;
    if (service.id == 'citizenship') {
      _openingService = true;
      try {
        await context.router.root.push(const CitizenshipRoute());
      } finally {
        _openingService = false;
      }
    } else if (service.id == 'real-estate') {
      _openingService = true;
      try {
        await context.router.root.push(const RealEstateRoute());
      } finally {
        _openingService = false;
      }
    } else if (service.action == ServiceAction.visaInformation) {
      _openingService = true;
      try {
        await context.router.root.push(VisaRoute());
      } finally {
        _openingService = false;
      }
    } else {
      getIt<NavigationService>().showMessage(
        context.l10n.page_unavailable_message,
      );
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ServicesCubit, RequestState<ServiceCatalogue>>(
    listenWhen: (_, state) =>
        state.status == RequestStatus.failure && state.data != null,
    listener: (context, state) => getIt<NavigationService>().showMessage(
      state.failure!.localizedMessage(context),
    ),
    builder: (context, state) => ReactiveValueListenableBuilder<String>(
      formControl: widget.form.queryControl,
      builder: (context, control, _) {
        final data = state.data;
        final services = data == null
            ? <CatalogueService>[]
            : ServicesStyles.filter(
                context,
                data,
                control.value ?? '',
                _category,
              );
        final light = context.theme.brightness == Brightness.light;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
                  .copyWith(
                    statusBarColor: context.colors.blackAlpha0,
                    systemNavigationBarColor: context.colors.surface,
                    systemNavigationBarIconBrightness: light
                        ? Brightness.dark
                        : Brightness.light,
                    systemNavigationBarContrastEnforced: false,
                  ),
          child: ColoredBox(
            key: const ValueKey('services-screen'),
            color: context.colors.surface,
            child: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: RefreshIndicator(
                    onRefresh: context.read<ServicesCubit>().load,
                    child: CustomScrollView(
                      key: const ValueKey('services-scroll'),
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              20.0.wMin,
                              16.0.hMax,
                              20.0.wMin,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    context.l10n.services_title,
                                    style: ServicesStyles.text(
                                      context,
                                      AppTypography.servicesTitle,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 16.0.hMax),
                                ServicesSearch(
                                  control: widget.form.queryControl,
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: 10.0.hMax),
                            child: ServicesFilters(
                              selected: _category,
                              onSelected: _selectCategory,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              20.0.wMin,
                              18.0.hMax,
                              20.0.wMin,
                              24.0.hMax + MediaQuery.paddingOf(context).bottom,
                            ),
                            child: data == null
                                ? state.status == RequestStatus.failure
                                      ? BaseErrorWidget(
                                          failure: state.failure,
                                          onRetry: context
                                              .read<ServicesCubit>()
                                              .load,
                                        )
                                      : const Center(
                                          child:
                                              CircularProgressIndicator.adaptive(),
                                        )
                                : services.isEmpty
                                ? BaseEmptyWidget(
                                    message: context.l10n.services_no_results,
                                    action: TextButton(
                                      onPressed: _reset,
                                      child: Text(
                                        context.l10n.services_reset_filters,
                                      ),
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final category
                                          in ServiceCategory.values.where(
                                            (category) => services.any(
                                              (service) =>
                                                  service.category == category,
                                            ),
                                          ))
                                        Padding(
                                          padding: EdgeInsets.only(
                                            bottom: 28.0.hMax,
                                          ),
                                          child: Builder(
                                            builder: (context) {
                                              final items = services
                                                  .where(
                                                    (service) =>
                                                        service.category ==
                                                        category,
                                                  )
                                                  .toList(growable: false);
                                              final featured = items
                                                  .where(
                                                    (service) =>
                                                        service.featured,
                                                  )
                                                  .toList(growable: false);
                                              final regular = items
                                                  .where(
                                                    (service) =>
                                                        !service.featured,
                                                  )
                                                  .toList(growable: false);
                                              return Column(
                                                key: ValueKey(
                                                  'services-section-${category.name}',
                                                ),
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Semantics(
                                                    header: true,
                                                    child: Text(
                                                      ServicesStyles.section(
                                                        context,
                                                        category,
                                                      ),
                                                      style: ServicesStyles.text(
                                                        context,
                                                        AppTypography
                                                            .servicesSection,
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(height: 12.0.hMax),
                                                  if (featured.isNotEmpty)
                                                    ServiceCatalogueGrid(
                                                      services: featured,
                                                      featured: true,
                                                      onSelected: _open,
                                                    ),
                                                  if (featured.isNotEmpty &&
                                                      regular.isNotEmpty)
                                                    SizedBox(height: 10.0.hMax),
                                                  if (regular.isNotEmpty)
                                                    ServiceCatalogueGrid(
                                                      services: regular,
                                                      featured: false,
                                                      onSelected: _open,
                                                    ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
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
