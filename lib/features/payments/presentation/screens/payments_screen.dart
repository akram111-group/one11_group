import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/invoice.dart';
import '../blocs/invoices_list/invoices_list_bloc.dart';
import '../widgets/payment_components.dart';
import '../widgets/payment_session.dart';
import '../widgets/payments_search.dart';
import '../widgets/payments_styles.dart';

@RoutePage()
class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({
    @QueryParam('applicationId') this.applicationId,
    super.key,
  });
  final String? applicationId;
  @override
  Widget build(BuildContext context) => PaymentSession(
    requestKey: applicationId,
    builder: (context, authenticated) => BlocProvider(
      create: (_) {
        final bloc = getIt<InvoicesListBloc>();
        if (authenticated) {
          bloc.add(InvoicesListFetchRequested(applicationId: applicationId));
        }
        return bloc;
      },
      child: BlocConsumer<InvoicesListBloc, InvoicesListState>(
        listenWhen: (_, state) =>
            state is InvoicesListFailure && state.data != null,
        listener: (context, state) => getIt<NavigationService>().showMessage(
          state.failure!.localizedMessage(context),
        ),
        builder: (context, state) => _PaymentsView(
          key: ValueKey(applicationId),
          state: state,
          authenticated: authenticated,
          applicationId: applicationId,
        ),
      ),
    ),
  );
}

class _PaymentsView extends StatefulWidget {
  const _PaymentsView({
    required this.state,
    required this.authenticated,
    this.applicationId,
    super.key,
  });
  final InvoicesListState state;
  final bool authenticated;
  final String? applicationId;
  @override
  State<_PaymentsView> createState() => _PaymentsViewState();
}

class _PaymentsViewState extends State<_PaymentsView> {
  final _scroll = ScrollController(), _search = FormControl<String>(value: '');
  late final StreamSubscription<String?> _searchSubscription;
  InvoiceStatus? _status;
  bool _opening = false;
  @override
  void initState() {
    super.initState();
    _searchSubscription = _search.valueChanges.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchSubscription.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (widget.authenticated) {
      final bloc = context.read<InvoicesListBloc>();
      final completed = bloc.stream
          .where(
            (state) =>
                state is InvoicesListSuccessful || state is InvoicesListFailure,
          )
          .take(1)
          .drain<void>();
      bloc.add(InvoicesListFetchRequested(applicationId: widget.applicationId));
      await completed;
    }
  }

  Future<void> _open(Invoice invoice) async {
    if (_opening) return;
    _opening = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await context.router.root.push(PaymentDetailRoute(invoiceId: invoice.id));
    } finally {
      _opening = false;
    }
  }

  Future<void> _back() async {
    if (context.router.canPop(ignoreParentRoutes: true)) {
      await context.router.maybePop();
    } else {
      await context.router.replace(const AccountOverviewRoute());
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoices = widget.state.data
        ?.where(
          (invoice) =>
              (_status == null || invoice.status == _status) &&
              invoice.matches(_search.value ?? ''),
        )
        .toList();
    return PaymentsSurface(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          key: const ValueKey('payments-screen'),
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: 24.0.hMax + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PaymentHeader(onBack: _back),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24.0.wMin,
                  16.0.hMax,
                  24.0.wMin,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.payments_title,
                      style: PaymentsStyles.text(
                        context,
                        AppTypography.portalTitle,
                      ),
                    ),
                    SizedBox(height: 4.0.hMax),
                    Text(
                      context.l10n.payments_description,
                      style: PaymentsStyles.text(
                        context,
                        AppTypography.portalDescription,
                        color: context.colors.secondaryText,
                      ),
                    ),
                    SizedBox(height: 20.0.hMax),
                    PaymentsSearch(control: _search),
                  ],
                ),
              ),
              SizedBox(height: 6.0.hMax),
              PaymentsFilters(
                selected: _status,
                onSelected: (value) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _status = value);
                },
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24.0.wMin,
                  10.0.hMax,
                  24.0.wMin,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.authenticated)
                      const PaymentGuest()
                    else if (invoices == null &&
                        widget.state is InvoicesListFailure)
                      BaseErrorWidget(
                        failure: widget.state.failure,
                        onRetry: _refresh,
                      )
                    else if (invoices == null)
                      const Center(child: CircularProgressIndicator.adaptive())
                    else if (invoices.isEmpty)
                      BaseEmptyWidget(message: context.l10n.payments_empty)
                    else
                      for (var i = 0; i < invoices.length; i++) ...[
                        if (i > 0) SizedBox(height: 12.0.hMax),
                        InvoiceCard(
                          invoice: invoices[i],
                          onPressed: () => _open(invoices[i]),
                        ),
                      ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
