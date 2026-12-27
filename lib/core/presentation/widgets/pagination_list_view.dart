import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/pagination/pagination_bloc.dart';
import 'base_empty_widget.dart';
import 'base_error_widget.dart';

class PaginationListView<T> extends StatelessWidget {
  const PaginationListView({
    super.key,
    required this.bloc,
    required this.itemBuilder,
  });
  final PaginationBloc<T> bloc;
  final Widget Function(BuildContext, T) itemBuilder;
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PaginationBloc<T>, PaginationState<T>>(
    bloc: bloc,
    builder: (context, state) => RefreshIndicator(
      onRefresh: () async {
        final completed = bloc.stream
            .where((state) => !state.loading)
            .take(1)
            .drain<void>();
        bloc.add(PaginationRefreshRequested());
        await completed;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth == 0 &&
              notification.metrics.extentAfter < 200 &&
              !state.loading &&
              state.failure == null &&
              state.items.isNotEmpty) {
            bloc.add(PaginationNextPageRequested());
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: state.items.isEmpty ? 1 : state.items.length + 1,
          itemBuilder: (context, index) {
            if (state.items.isEmpty) {
              return SizedBox(
                height: 320,
                child: state.loading
                    ? const Center(child: CircularProgressIndicator.adaptive())
                    : state.failure != null
                    ? BaseErrorWidget(
                        failure: state.failure,
                        onRetry: () => bloc.add(PaginationRefreshRequested()),
                      )
                    : const BaseEmptyWidget(),
              );
            }
            if (index < state.items.length) {
              return itemBuilder(context, state.items[index]);
            }
            if (state.failure != null) {
              return BaseErrorWidget(
                failure: state.failure,
                onRetry: () => bloc.add(PaginationRetryRequested()),
              );
            }
            return state.loading
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  )
                : const SizedBox.shrink();
          },
        ),
      ),
    ),
  );
}
