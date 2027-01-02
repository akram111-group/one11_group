import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/service_catalogue.dart';
import '../blocs/services/services_bloc.dart';
import '../service_navigation.dart';
import '../ui-models/services_search_input.dart';
import '../widgets/service_catalogue_grid.dart';
import '../widgets/services_filters.dart';
import '../widgets/services_search.dart';
import '../widgets/services_styles.dart';

@RoutePage()
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    builder: (context, _) => BlocProvider(
      key: ValueKey(getIt<AuthBloc>().revision),
      create: (_) => getIt<ServicesBloc>()..add(ServicesRequested()),
      child: ServicesSearchInputFormBuilder(
        model: const ServicesSearchInput(),
        builder: (context, form, child) => _ServicesView(form: form),
      ),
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
  late final StreamSubscription<String?> _changes;
  final _navigation = ServiceNavigation();
  @override
  void initState() {
    super.initState();
    final bloc = context.read<ServicesBloc>();
    _changes = widget.form.queryControl.valueChanges.listen((value) {
      bloc.add(ServicesQueryChanged(value ?? ''));
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    _scroll.dispose();
    super.dispose();
  }

  void _selectCategory(ServiceCategory? category) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<ServicesBloc>().add(ServicesCategorySelected(category));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _reset() {
    context.read<ServicesBloc>().add(ServicesFiltersCleared());
    widget.form.queryControl.updateValue('');
    FocusManager.instance.primaryFocus?.unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _open(CatalogueService service) =>
      _navigation.open(context, service.id, service.arabicName);

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ServicesBloc, ServicesState>(
    listenWhen: (_, state) => state is ServicesFailure && state.data != null,
    listener: (context, state) => getIt<NavigationService>().showMessage(
      state.failure!.localizedMessage(context),
    ),
    builder: (context, state) {
      final bloc = context.read<ServicesBloc>();
      final data = state.data;
      final categories = data?.categories ?? bloc.categories;
      final failed = data == null && state is ServicesFailure;
      final services = data?.services ?? const <CatalogueService>[];
      final light = context.theme.brightness == Brightness.light;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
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
                child: LayoutBuilder(
                  builder: (context, bounds) => RefreshIndicator(
                    onRefresh: () async {
                      final completed = bloc.stream
                          .where(
                            (state) =>
                                state is ServicesSuccessful ||
                                state is ServicesFailure,
                          )
                          .take(1)
                          .drain<void>();
                      bloc.add(ServicesRequested(fresh: true));
                      await completed;
                    },
                    child: CustomScrollView(
                      key: const ValueKey('services-scroll'),
                      scrollCacheExtent: const ScrollCacheExtent.pixels(0),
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
                        if (categories.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(top: 10.0.hMax),
                              child: ServicesFilters(
                                selected: bloc.category,
                                categories: categories,
                                onSelected: _selectCategory,
                              ),
                            ),
                          ),
                        if (failed)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: BaseErrorWidget(
                              failure: state.failure,
                              onRetry: () => bloc.add(ServicesRequested()),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              20.0.wMin,
                              18.0.hMax,
                              20.0.wMin,
                              24.0.hMax + MediaQuery.paddingOf(context).bottom,
                            ),
                            sliver: data != null && services.isNotEmpty
                                ? ServiceCatalogueGrid(
                                    catalogue: data,
                                    availableWidth:
                                        bounds.maxWidth - 2 * 20.0.wMin,
                                    onSelected: _open,
                                  )
                                : SliverToBoxAdapter(
                                    child: data == null
                                        ? const ListSkeleton(thumbnail: true)
                                        : BaseEmptyWidget(
                                            message: context
                                                .l10n
                                                .services_no_results,
                                            action:
                                                bloc.category == null &&
                                                    (widget
                                                                .form
                                                                .queryControl
                                                                .value ??
                                                            '')
                                                        .trim()
                                                        .isEmpty
                                                ? null
                                                : TextButton(
                                                    onPressed: _reset,
                                                    child: Text(
                                                      context
                                                          .l10n
                                                          .services_reset_filters,
                                                    ),
                                                  ),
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
        ),
      );
    },
  );
}
