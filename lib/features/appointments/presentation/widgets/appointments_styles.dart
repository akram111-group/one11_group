import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/appointment.dart';

abstract final class AppointmentsStyles {
  static String title(BuildContext context, Appointment event) {
    final label = event.label(Directionality.of(context) == TextDirection.rtl);
    return label.isEmpty ? context.l10n.appointments_generic : label;
  }

  static String meetingType(
    BuildContext context,
    AppointmentFormat format, {
    bool compact = false,
  }) => switch (format) {
    AppointmentFormat.videoCall => context.l10n.appointments_video,
    AppointmentFormat.officeVisit =>
      compact
          ? context.l10n.appointments_office_short
          : context.l10n.appointments_office,
    AppointmentFormat.phoneCall => context.l10n.booking_phone,
  };

  static String status(BuildContext context, Appointment event) =>
      statusLabel(context, event.status);

  static String statusLabel(BuildContext context, String status) {
    final l = context.l10n;
    return switch (status.toLowerCase()) {
      'pending' => l.appointments_pending,
      'proposed' => l.appointments_proposed,
      'underreview' || 'under_review' || 'under review' => l.app_status_review,
      'unapproved' || 'unapprove' => l.appointments_unapproved,
      'confirmed' => l.appointments_confirmed,
      'cancelled' || 'canceled' => l.appointments_cancelled,
      'completed' => l.appointments_completed,
      'scheduled' => l.appointments_scheduled,
      'approved' => l.appointments_approved,
      'rejected' => l.appointments_rejected,
      'rescheduled' => l.appointments_rescheduled,
      _ => status,
    };
  }

  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 16,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: Size.square(
      asset.path == Assets.icons.svg.appointments.book.path
          ? 20.5367
          : asset.path.endsWith('_time.svg') ||
                asset.path.endsWith('_video.svg') ||
                asset.path.endsWith('_office.svg') ||
                asset.path == Assets.icons.svg.appointments.time.path ||
                asset.path == Assets.icons.svg.appointments.video.path
          ? 12.1353
          : 14.9358,
    ),
    size: size,
    color: color ?? context.colors.portalSupportingText,
    mirrorInRtl: directional,
  );
  static String locale(BuildContext context) =>
      Localizations.localeOf(context).languageCode;
  // Keep the form, calendar and shared summaries consistent with the picker
  // even when the device uses a 24-hour clock.
  static String time(BuildContext context, TimeOfDay value) =>
      MaterialLocalizations.of(
        context,
      ).formatTimeOfDay(value, alwaysUse24HourFormat: false);

  static String appointmentTime(BuildContext context, DateTime officeTime) =>
      time(context, TimeOfDay.fromDateTime(officeTime));

  static String month(BuildContext context, DateTime value) =>
      DateFormat.yMMMM(locale(context)).format(value);
  static String selectedDay(BuildContext context, DateTime value) =>
      DateFormat('EEE d MMM', locale(context)).format(value);
  static String number(BuildContext context, int value) =>
      NumberFormat.decimalPattern(locale(context)).format(value);
  static String weekday(BuildContext context, int weekday) => switch (weekday) {
    1 => context.l10n.appointments_monday,
    2 => context.l10n.appointments_tuesday,
    3 => context.l10n.appointments_wednesday,
    4 => context.l10n.appointments_thursday,
    5 => context.l10n.appointments_friday,
    6 => context.l10n.appointments_saturday,
    _ => context.l10n.appointments_sunday,
  };
  static (SvgGenImage, SvgGenImage, SvgGenImage) itemIcons(
    Appointment item, {
    required bool listView,
  }) {
    final a = Assets.icons.svg.appointments;
    if (!listView) {
      return (
        a.time,
        item.format == AppointmentFormat.videoCall
            ? a.video
            : a.biometricsOffice,
        a.appointmentChevron,
      );
    }
    return switch (item.id) {
      'design-wealth-review' => (a.wealthTime, a.wealthVideo, a.wealthChevron),
      'design-biometrics' => (
        a.biometricsTime,
        a.biometricsOffice,
        a.biometricsChevron,
      ),
      'design-diligence' => (
        a.diligenceTime,
        a.diligenceVideo,
        a.diligenceChevron,
      ),
      'design-cbi' => (a.cbiTime, a.cbiOffice, a.cbiChevron),
      'design-attestation' => (
        a.attestationTime,
        a.attestationOffice,
        a.attestationChevron,
      ),
      _ => (
        a.time,
        item.format == AppointmentFormat.videoCall
            ? a.video
            : a.biometricsOffice,
        a.appointmentChevron,
      ),
    };
  }

  static String badgeMonth(BuildContext context, DateTime date) =>
      (date.month == 9
              ? context.l10n.appointments_badge_september
              : DateFormat.MMM(locale(context)).format(date))
          .toUpperCase();
}
