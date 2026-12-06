import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/pagination/pagination_cubit.dart';
import 'base_empty_widget.dart';
import 'base_error_widget.dart';

class PaginationListView<T> extends StatelessWidget {
  const PaginationListView({
    super.key,
    required this.cubit,
    required this.itemBuilder,
  });
  final PaginationCubit<T> cubit;
  final Widget Function(BuildContext, T) itemBuilder;
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PaginationCubit<T>, PaginationState<T>>(
    bloc: cubit,
    builder: (context, state) => RefreshIndicator(
      onRefresh: cubit.refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth == 0 &&
              notification.metrics.extentAfter < 200 &&
              !state.loading &&
              state.failure == null &&
              state.items.isNotEmpty) {
            cubit.loadMore();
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
                        onRetry: cubit.refresh,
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
                onRetry: cubit.retry,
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
