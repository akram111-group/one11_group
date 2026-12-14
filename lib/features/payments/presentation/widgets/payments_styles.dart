import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/invoice.dart';

abstract final class PaymentsStyles {
  static bool rtl(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl;
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static String date(BuildContext context, DateTime value) => DateFormat(
    'd MMM yyyy',
    Localizations.localeOf(context).languageCode,
  ).format(value);
  static String amount(BuildContext context, InvoiceAmount value) {
    final formatter = NumberFormat.currency(
      locale: Localizations.localeOf(context).languageCode,
      symbol: '${value.currency} ',
      decimalDigits: value.minorUnits % 100 == 0 ? 0 : 2,
    );
    return formatter.format(value.minorUnits / 100).trim();
  }

  static String status(BuildContext context, InvoiceStatus value) =>
      switch (value) {
        InvoiceStatus.due => context.l10n.payments_due,
        InvoiceStatus.overdue => context.l10n.payments_overdue,
        InvoiceStatus.paid => context.l10n.payments_paid,
      };
  static String dateLabel(BuildContext context, Invoice invoice) {
    if (invoice.status == InvoiceStatus.paid) {
      return invoice.paidDate == null
          ? context.l10n.payments_paid
          : context.l10n.payments_paid_date(date(context, invoice.paidDate!));
    }
    return context.l10n.payments_due_date(date(context, invoice.dueDate));
  }

  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 15,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: Size.square(
      asset.path.endsWith('back.svg') || asset.path.endsWith('search.svg')
          ? 18.67
          : asset.path.endsWith('application.svg')
          ? 22.4037
          : asset.path.endsWith('chevron.svg')
          ? asset.path.endsWith('pay_chevron.svg')
                ? 16.8027
                : 14.9358
          : asset.path.endsWith('date.svg') || asset.path.endsWith('pdf.svg')
          ? 14.002
          : 12.1353,
    ),
    size: size,
    color: color ?? context.colors.accountSupportingText,
    mirrorInRtl: directional,
  );
  static SvgGenImage statusIcon(Invoice item, {bool detail = false}) {
    final a = Assets.icons.svg.payments;
    return switch (item.status) {
      InvoiceStatus.due => detail ? a.detailDue : a.due,
      InvoiceStatus.overdue => a.overdue,
      InvoiceStatus.paid =>
        item.id == 'INV-1987-01' ? a.paidAttestation : a.paidService,
    };
  }

  static SvgGenImage dateIcon(Invoice item) {
    final a = Assets.icons.svg.payments;
    return switch (item.status) {
      InvoiceStatus.due => a.dueDate,
      InvoiceStatus.overdue => a.overdueDate,
      InvoiceStatus.paid =>
        item.id == 'INV-1987-01' ? a.paidAttestationDate : a.paidServiceDate,
    };
  }
}
