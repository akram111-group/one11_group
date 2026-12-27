import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../../services/presentation/service_navigation.dart';
import '../../domain/entities/home_overview.dart';
import '../blocs/home/home_bloc.dart';
import '../blocs/home_search/home_search_bloc.dart';
import '../ui-models/home_search_input.dart';
import 'home_service_grid.dart';

class HomeServiceResults extends StatefulWidget {
  const HomeServiceResults({
    required this.overview,
    required this.form,
    super.key,
  });
  final HomeOverview overview;
  final HomeSearchInputForm form;
  @override
  State<HomeServiceResults> createState() => _HomeServiceResultsState();
}

class _HomeServiceResultsState extends State<HomeServiceResults> {
  final _navigation = ServiceNavigation();
  final _search = getIt<HomeSearchBloc>();
  StreamSubscription<String?>? _subscription;
  @override
  void initState() {
    super.initState();
    _search.add(HomeSearchQueryChanged(widget.form.queryControl.value ?? ''));
    _subscription = widget.form.queryControl.valueChanges.listen(
      (value) => _search.add(HomeSearchQueryChanged(value ?? '')),
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    unawaited(_search.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeBloc>().state;
    return BlocBuilder<HomeSearchBloc, HomeSearchState>(
      bloc: _search,
      builder: (context, state) {
        final searching = _search.query.isNotEmpty;
        if (!searching && home.data == null) {
          if (home is HomeFailure) {
            return BaseErrorWidget(
              failure: home.failure,
              onRetry: () => context.read<HomeBloc>().add(HomeRequested()),
            );
          }
          return const HomeServiceSkeleton(key: ValueKey('home-quick-loading'));
        }
        final services = searching
            ? state.data?.services ?? <HomeService>[]
            : widget.overview.services;
        final loading = searching && state is HomeSearchLoading;
        final failed = searching && state is HomeSearchFailure;
        if (loading && services.isEmpty) {
          return const HomeServiceSkeleton(
            key: ValueKey('home-search-loading'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (services.isNotEmpty)
              HomeServiceGrid(
                overview: widget.overview,
                services: services,
                onNavigate: (service) =>
                    _navigation.open(context, service.slug, service.arabicName),
              ),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(
                    key: ValueKey('home-search-more-loading'),
                  ),
                ),
              )
            else if (failed)
              BaseErrorWidget(
                failure: state.failure,
                onRetry: () => _search.add(HomeSearchRetryRequested()),
              )
            else if (services.isEmpty)
              BaseEmptyWidget(
                message: context.l10n.home_no_results,
                action: searching
                    ? TextButton(
                        onPressed: () =>
                            widget.form.queryControl.updateValue(''),
                        child: Text(context.l10n.home_clear_search),
                      )
                    : null,
              )
            else if (searching && state.data?.hasMore == true)
              TextButton(
                key: const ValueKey('home-search-more'),
                onPressed: () => _search.add(HomeSearchNextPageRequested()),
                child: Text(context.l10n.home_load_more),
              ),
          ],
        );
      },
    );
  }
}
