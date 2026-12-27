import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/invoice.dart';
import '../blocs/invoice_details/invoice_details_bloc.dart';
import '../widgets/payment_components.dart';
import '../widgets/payment_session.dart';
import '../widgets/payments_styles.dart';

@RoutePage()
class PaymentDetailScreen extends StatelessWidget {
  const PaymentDetailScreen({
    @PathParam('invoiceId') required this.invoiceId,
    super.key,
  });
  final String invoiceId;
  @override
  Widget build(BuildContext context) => PaymentSession(
    requestKey: invoiceId,
    builder: (context, authenticated) => BlocProvider(
      create: (_) {
        final bloc = getIt<InvoiceDetailsBloc>();
        if (authenticated) {
          bloc.add(InvoiceDetailsFetchRequested(invoiceId: invoiceId));
        }
        return bloc;
      },
      child: BlocConsumer<InvoiceDetailsBloc, InvoiceDetailsState>(
        listenWhen: (_, state) =>
            state is InvoiceDetailsFailure && state.data != null,
        listener: (context, state) => getIt<NavigationService>().showMessage(
          state.failure!.localizedMessage(context),
        ),
        builder: (context, state) => _PaymentDetail(
          key: ValueKey(invoiceId),
          state: state,
          authenticated: authenticated,
          invoiceId: invoiceId,
        ),
      ),
    ),
  );
}

class _PaymentDetail extends StatefulWidget {
  const _PaymentDetail({
    required this.state,
    required this.authenticated,
    required this.invoiceId,
    super.key,
  });
  final InvoiceDetailsState state;
  final bool authenticated;
  final String invoiceId;
  @override
  State<_PaymentDetail> createState() => _PaymentDetailState();
}

class _PaymentDetailState extends State<_PaymentDetail> {
  final _scroll = ScrollController();
  bool _opening = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (widget.authenticated) {
      final bloc = context.read<InvoiceDetailsBloc>();
      final completed = bloc.stream
          .where(
            (state) =>
                state is InvoiceDetailsSuccessful ||
                state is InvoiceDetailsFailure,
          )
          .take(1)
          .drain<void>();
      bloc.add(InvoiceDetailsFetchRequested(invoiceId: widget.invoiceId));
      await completed;
    }
  }

  Future<void> _back() async {
    if (_opening) return;
    _opening = true;
    try {
      final router = context.router.root;
      if (router.canPop()) {
        await router.maybePop();
      } else {
        await router.replace(
          HomeRoute(
            children: [
              AccountRoute(
                children: [const AccountOverviewRoute(), PaymentsRoute()],
              ),
            ],
          ),
        );
      }
    } finally {
      _opening = false;
    }
  }

  Future<void> _application(Invoice invoice) async {
    if (_opening) return;
    _opening = true;
    try {
      await context.router.root.navigate(
        HomeRoute(
          children: [
            ApplicationsRoute(
              children: [
                const ApplicationsOverviewRoute(),
                ApplicationDetailRoute(applicationId: invoice.applicationId),
              ],
            ),
          ],
        ),
      );
    } finally {
      _opening = false;
    }
  }

  void _pdf() =>
      getIt<NavigationService>().showMessage(context.l10n.payments_pdf_pending);
  void _pay() => getIt<NavigationService>().showMessage(
    context.l10n.payments_checkout_pending,
  );
  @override
  Widget build(BuildContext context) {
    final invoice = widget.authenticated ? widget.state.data : null;
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: PaymentsSurface(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            key: const ValueKey('payment-detail-screen'),
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: 24.0.hMax),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PaymentHeader(
                  onBack: _back,
                  onPdf: invoice == null ? null : _pdf,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24.0.wMin,
                    20.0.hMax,
                    24.0.wMin,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!widget.authenticated)
                        const PaymentGuest()
                      else if (invoice == null &&
                          widget.state is InvoiceDetailsFailure)
                        BaseErrorWidget(
                          failure: widget.state.failure,
                          onRetry: _refresh,
                        )
                      else if (invoice == null)
                        const Center(
                          child: CircularProgressIndicator.adaptive(),
                        )
                      else ...[
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: InvoiceBadge(invoice: invoice, detail: true),
                        ),
                        SizedBox(height: 8.0.hMax),
                        Text(
                          PaymentsStyles.amount(context, invoice.amount),
                          key: const ValueKey('payment-detail-amount'),
                          style: PaymentsStyles.text(
                            context,
                            AppTypography.paymentsAmount,
                          ),
                        ),
                        SizedBox(height: 12.0.hMax),
                        Text(
                          invoice.label(PaymentsStyles.rtl(context)),
                          style: PaymentsStyles.text(
                            context,
                            AppTypography.paymentsDetailTitle,
                          ),
                        ),
                        SizedBox(height: 4.0.hMax),
                        Text(
                          '${invoice.id} · ${PaymentsStyles.dateLabel(context, invoice)}',
                          style: PaymentsStyles.text(
                            context,
                            AppTypography.paymentsDetailReference,
                            color: context.colors.accountSupportingText,
                          ),
                        ),
                        SizedBox(height: 24.0.hMax),
                        _InvoiceApplication(
                          invoice: invoice,
                          onPressed: () => _application(invoice),
                        ),
                        SizedBox(height: 12.0.hMax),
                        _InvoiceBreakdown(invoice: invoice),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          invoice != null && invoice.status != InvoiceStatus.paid
          ? ColoredBox(
              color: context.colors.surface,
              child: SafeArea(
                top: false,
                minimum: EdgeInsets.fromLTRB(
                  24.0.wMin,
                  16.0.hMax,
                  24.0.wMin,
                  16.0.hMax,
                ),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 432),
                    child: SizedBox(
                      width: double.infinity,
                      child: BaseElevatedButton.primary(
                        key: const ValueKey('payment-pay'),
                        label: context.l10n.payments_pay,
                        onPressed: _pay,
                        iconSpacing: 0,
                        trailing: PaymentsStyles.icon(
                          context,
                          Assets.icons.svg.payments.payChevron,
                          size: 18,
                          color: context.colors.brown950,
                          directional: true,
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(0, 56.0.hMax),
                          padding: EdgeInsets.symmetric(
                            horizontal: 24.0.wMin,
                            vertical: 14.0.hMax,
                          ),
                          backgroundColor: context.colors.gold500,
                          foregroundColor: context.colors.brown950,
                          textStyle: PaymentsStyles.text(
                            context,
                            AppTypography.paymentsPay,
                            color: context.colors.brown950,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _InvoiceApplication extends StatelessWidget {
  const _InvoiceApplication({required this.invoice, required this.onPressed});
  final Invoice invoice;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.accountCardSurface,
    borderRadius: BorderRadius.circular(16.0.wMin),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: const ValueKey('payment-application'),
      onTap: onPressed,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16.0.wMin,
          vertical: 14.0.hMax,
        ),
        child: Row(
          children: [
            PaymentsStyles.icon(
              context,
              Assets.icons.svg.payments.application,
              size: 24,
              color: context.colors.onSurface,
            ),
            SizedBox(width: 14.0.wMin),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.payments_application,
                    style: PaymentsStyles.text(
                      context,
                      AppTypography.paymentsApplicationCaption,
                      color: context.colors.accountSupportingText,
                    ),
                  ),
                  Text(
                    invoice.applicationLabel(PaymentsStyles.rtl(context)),
                    style: PaymentsStyles.text(
                      context,
                      AppTypography.paymentsApplication,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 14.0.wMin),
            PaymentsStyles.icon(
              context,
              Assets.icons.svg.payments.applicationChevron,
              size: 16,
              directional: true,
            ),
          ],
        ),
      ),
    ),
  );
}

class _InvoiceBreakdown extends StatelessWidget {
  const _InvoiceBreakdown({required this.invoice});
  final Invoice invoice;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(22.0.wMin),
    ),
    padding: EdgeInsets.symmetric(horizontal: 16.0.wMin, vertical: 8.0.hMax),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 8.0.hMax),
          child: Text(
            context.l10n.payments_breakdown,
            style: PaymentsStyles.text(
              context,
              AppTypography.applicationsSection,
            ),
          ),
        ),
        if (invoice.lines.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0.hMax),
            child: Text(
              context.l10n.payments_breakdown_pending,
              style: PaymentsStyles.text(
                context,
                AppTypography.paymentsLineLabel,
                color: context.colors.secondaryText,
              ),
            ),
          ),
        for (var i = 0; i < invoice.lines.length; i++)
          _BreakdownRow(
            label: PaymentsStyles.rtl(context)
                ? invoice.lines[i].arabicTitle
                : invoice.lines[i].title,
            amount: invoice.lines[i].amount,
            divider: i > 0,
          ),
        _BreakdownRow(
          label: context.l10n.payments_total,
          amount: invoice.amount,
          divider: true,
          total: true,
        ),
      ],
    ),
  );
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    required this.divider,
    this.total = false,
  });
  final String label;
  final InvoiceAmount amount;
  final bool divider, total;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: divider
          ? Border(top: BorderSide(color: context.colors.outline))
          : null,
    ),
    padding: EdgeInsets.symmetric(vertical: 12.0.hMax),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final left = Text(
          label,
          style: PaymentsStyles.text(
            context,
            total
                ? AppTypography.applicationsSection
                : AppTypography.paymentsLineLabel,
            color: total
                ? context.colors.onSurface
                : context.colors.secondaryText,
          ),
        );
        final right = Text(
          PaymentsStyles.amount(context, amount),
          textAlign: TextAlign.end,
          style: PaymentsStyles.text(
            context,
            total
                ? AppTypography.applicationsSection
                : AppTypography.paymentsLineValue,
          ),
        );
        return bounds.maxWidth < 290 ||
                MediaQuery.textScalerOf(context).scale(14) > 20
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  left,
                  SizedBox(height: 4.0.hMax),
                  right,
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: left),
                  SizedBox(width: 12.0.wMin),
                  right,
                ],
              );
      },
    ),
  );
}
