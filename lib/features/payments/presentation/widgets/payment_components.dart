import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/invoice.dart';
import 'payments_styles.dart';

class PaymentsSurface extends StatelessWidget {
  const PaymentsSurface({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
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
        color: context.colors.surface,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class PaymentHeader extends StatelessWidget {
  const PaymentHeader({required this.onBack, this.onPdf, super.key});
  final VoidCallback onBack;
  final VoidCallback? onPdf;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          key: const ValueKey('payments-back'),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: onBack,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints(
            minWidth: 48.0.wMin,
            minHeight: 48.0.hMax,
          ),
          icon: Container(
            width: 40.0.wMin,
            height: 40.0.wMin,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.accountCardSurface,
            ),
            child: PaymentsStyles.icon(
              context,
              Assets.icons.svg.payments.back,
              size: 20,
              color: context.colors.onSurface,
              directional: true,
            ),
          ),
        ),
        if (onPdf != null)
          TextButton(
            key: const ValueKey('payments-pdf'),
            style: TextButton.styleFrom(
              minimumSize: Size(0, 48.0.hMax),
              padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
              shape: const StadiumBorder(),
            ),
            onPressed: onPdf,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 14.0.wMin,
                vertical: 8.0.hMax,
              ),
              decoration: BoxDecoration(
                color: context.colors.accountCardSurface,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PaymentsStyles.icon(
                    context,
                    Assets.icons.svg.payments.pdf,
                    color: context.colors.onSurface,
                  ),
                  SizedBox(width: 6.0.wMin),
                  Text(
                    context.l10n.payments_pdf,
                    style: PaymentsStyles.text(
                      context,
                      AppTypography.applicationsFactValue,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class InvoiceBadge extends StatelessWidget {
  const InvoiceBadge({required this.invoice, this.detail = false, super.key});
  final Invoice invoice;
  final bool detail;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (background, foreground) = switch (invoice.status) {
      InvoiceStatus.due => (c.warningContainer, c.warning),
      InvoiceStatus.overdue => (c.errorContainer, c.error),
      InvoiceStatus.paid => (c.successContainer, c.success),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.0.wMin, vertical: 4.0.hMax),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PaymentsStyles.icon(
            context,
            PaymentsStyles.statusIcon(invoice, detail: detail),
            size: 13,
            color: foreground,
          ),
          SizedBox(width: 4.0.wMin),
          Flexible(
            child: Text(
              PaymentsStyles.status(context, invoice.status),
              style: PaymentsStyles.text(
                context,
                AppTypography.applicationsBadge,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class InvoiceCard extends StatelessWidget {
  const InvoiceCard({
    required this.invoice,
    required this.onPressed,
    super.key,
  });
  final Invoice invoice;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.accountCardSurface,
    borderRadius: BorderRadius.circular(22.0.wMin),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('invoice-${invoice.id}'),
      onTap: onPressed,
      child: Padding(
        padding: EdgeInsets.all(16.0.wMin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, bounds) {
                final title = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.label(PaymentsStyles.rtl(context)),
                      style: PaymentsStyles.text(
                        context,
                        AppTypography.paymentsCardTitle,
                      ),
                    ),
                    SizedBox(height: 6.0.hMax),
                    Text(
                      invoice.applicationLabel(PaymentsStyles.rtl(context)),
                      style: PaymentsStyles.text(
                        context,
                        AppTypography.paymentsMetadata,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                    Text(
                      invoice.id,
                      textDirection: TextDirection.ltr,
                      style: PaymentsStyles.text(
                        context,
                        AppTypography.paymentsMetadata,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                  ],
                );
                return bounds.maxWidth < 290 ||
                        MediaQuery.textScalerOf(context).scale(15) > 20
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title,
                          SizedBox(height: 8.0.hMax),
                          InvoiceBadge(invoice: invoice),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: title),
                          SizedBox(width: 8.0.wMin),
                          InvoiceBadge(invoice: invoice),
                        ],
                      );
              },
            ),
            SizedBox(height: 12.0.hMax),
            LayoutBuilder(
              builder: (context, bounds) {
                final date = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PaymentsStyles.icon(
                      context,
                      PaymentsStyles.dateIcon(invoice),
                    ),
                    SizedBox(width: 6.0.wMin),
                    Flexible(
                      child: Text(
                        PaymentsStyles.dateLabel(context, invoice),
                        style: PaymentsStyles.text(
                          context,
                          AppTypography.paymentsMetadata,
                          color: context.colors.accountSupportingText,
                        ),
                      ),
                    ),
                  ],
                );
                final amount = Text(
                  PaymentsStyles.amount(context, invoice.amount),
                  style: PaymentsStyles.text(
                    context,
                    AppTypography.paymentsCardAmount,
                  ),
                );
                return bounds.maxWidth < 290 ||
                        MediaQuery.textScalerOf(context).scale(17) > 23
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          date,
                          SizedBox(height: 8.0.hMax),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: amount,
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: date),
                          SizedBox(width: 8.0.wMin),
                          amount,
                        ],
                      );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
