import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../../appointments/data/services/appointments_clock.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../../appointments/domain/entities/appointment_request.dart';
import '../../../appointments/presentation/screens/appointment_booking_screen.dart';
import '../../../appointments/presentation/widgets/appointments_styles.dart';
import '../../data/models/family_member_draft.dart';
import '../../data/repositories/application_files.dart';
import '../../domain/entities/application.dart';
import '../blocs/application_actions/application_actions_bloc.dart';
import 'application_session.dart';

class ApplicationActionsScope extends StatelessWidget {
  const ApplicationActionsScope({
    required this.child,
    required this.refresh,
    super.key,
  });
  final Widget child;
  final VoidCallback refresh;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ApplicationActionsBloc>(),
    child: BlocConsumer<ApplicationActionsBloc, ApplicationActionsState>(
      listener: (context, state) {
        if (!context.read<ApplicationActionsBloc>().files.current) return;
        final l = context.l10n;
        if (state is ApplicationActionsFailure) {
          _message(context, switch (state.action) {
            ApplicationAction.tracking => l.app_tracking_unavailable,
            ApplicationAction.file => l.intake_file_unavailable,
            _ => l.app_request_failed,
          });
        }
        if (state is! ApplicationActionsSuccessful) return;
        _message(context, switch (state.action) {
          ApplicationAction.deletion => l.app_delete_pending,
          ApplicationAction.delivery => l.app_shipped,
          ApplicationAction.transfer => l.intake_uploaded,
          ApplicationAction.file => l.intake_saved,
          ApplicationAction.tracking =>
            state.status.isEmpty ? l.app_tracking_unavailable : state.status,
        });
        if (state.action == ApplicationAction.deletion) {
          ApplicationSession.applicationCreated.value++;
        }
        if (state.action != ApplicationAction.file &&
            state.action != ApplicationAction.tracking) {
          refresh();
        }
      },
      builder: (context, state) => Stack(
        children: [
          AbsorbPointer(
            absorbing: state is ApplicationActionsLoading,
            child: child,
          ),
          if (state is ApplicationActionsLoading)
            const SafeArea(child: LinearProgressIndicator()),
        ],
      ),
    ),
  );
}

void _message(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class ApplicationOptions extends StatelessWidget {
  const ApplicationOptions({
    required this.item,
    required this.refresh,
    super.key,
  });
  final ApplicationRecord item;
  final VoidCallback refresh;

  Future<void> _book(BuildContext context) async {
    final bloc = context.read<ApplicationActionsBloc>();
    final result = await AppointmentBookingScreen.open(
      context,
      applicationId: item.id,
      selected: getIt<AppointmentsClock>().now().toUtc().add(
        AppointmentDates.officeOffset,
      ),
    );
    if (!context.mounted || !bloc.files.current || result == null) return;
    _message(
      context,
      result.$2 == AppointmentRequestResult.submitted
          ? context.l10n.booking_sent
          : context.l10n.booking_uncertain,
    );
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final primary = item.familyRoot == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.visits.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(l.appointments_title, style: context.titleMedium),
          for (final visit in item.visits)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(
                l.app_visit_time(
                  DateFormat.yMMMd(locale).format(visit.start),
                  DateFormat.Hm(locale).format(visit.start),
                ),
              ),
              subtitle: visit.status.isEmpty
                  ? null
                  : Text(AppointmentsStyles.statusLabel(context, visit.status)),
            ),
        ],
        if (primary) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('application-book'),
            onPressed: () => _book(context),
            icon: const Icon(Icons.event_available_outlined),
            label: Text(l.appointments_book, textAlign: TextAlign.center),
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(l.app_actions),
            children: [
              for (final format in ApplicationExport.values)
                ListTile(
                  leading: Icon(
                    format == ApplicationExport.pdf
                        ? Icons.picture_as_pdf_outlined
                        : Icons.table_chart_outlined,
                  ),
                  title: Text(
                    format == ApplicationExport.pdf
                        ? l.app_export_pdf
                        : l.app_export_excel,
                  ),
                  onTap: () => context.read<ApplicationActionsBloc>().add(
                    ApplicationExportRequested(item.id, format),
                  ),
                ),
              if (!item.deletionPending)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  textColor: Theme.of(context).colorScheme.error,
                  title: Text(l.app_delete_request),
                  onTap: () => _confirm(context, item),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class ApplicationDeliveryActions extends StatelessWidget {
  const ApplicationDeliveryActions({
    required this.item,
    required this.target,
    super.key,
  });
  final ApplicationRecord item;
  final DeliveryTarget target;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final task = target.task;
    final doc = target.document;
    final replace =
        doc != null &&
        doc.id != null &&
        doc.review == DocumentReview.rejected &&
        doc.transfer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (task != null && task.attachment != null)
          TextButton.icon(
            onPressed: () => context.read<ApplicationActionsBloc>().add(
              AttachmentDownloadRequested(item.id, task),
            ),
            icon: const Icon(Icons.download_outlined),
            label: Text(l.app_attachment),
          ),
        if (replace)
          OutlinedButton(
            onPressed: () => _confirm(context, item, replacement: doc),
            child: Text(l.app_send_link),
          ),
        if (target.canSubmit)
          OutlinedButton(
            onPressed: () => _confirm(context, item, delivery: target),
            child: Text(l.app_send_original),
          ),
        if (target.courier.isNotEmpty)
          Text('${l.app_courier} · ${target.courier}'),
        if (target.tracking.isNotEmpty)
          Text('${l.app_tracking} · ${target.tracking}'),
        if (target.canTrack)
          TextButton(
            onPressed: () => context.read<ApplicationActionsBloc>().add(
              TrackingRequested(item.id, target),
            ),
            child: Text(l.app_track),
          ),
      ],
    );
  }
}

Future<void> _confirm(
  BuildContext context,
  ApplicationRecord item, {
  DeliveryTarget? delivery,
  ApplicationDocument? replacement,
}) async {
  final bloc = context.read<ApplicationActionsBloc>();
  final l = context.l10n;
  final form = GlobalKey<FormState>();
  final action = delivery != null
      ? l.app_ship_confirm
      : replacement != null
      ? l.app_send_link
      : l.app_delete_request;
  var courier = '', tracking = '', kind = '', link = '';
  final result = await showDialog<ApplicationActionsEvent>(
    context: context,
    builder: (dialog) => BlocBuilder<AuthBloc, AuthStatus>(
      bloc: getIt<AuthBloc>(),
      builder: (_, status) => !bloc.files.current || bloc.isClosed
          ? AlertDialog(content: Text(l.applications_sign_in))
          : AlertDialog(
              scrollable: true,
              title: Text(action),
              content: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (delivery != null) ...[
                      TextFormField(
                        decoration: InputDecoration(labelText: l.app_courier),
                        maxLength: 150,
                        validator: (s) => (s ?? '').trim().isEmpty
                            ? l.field_required_message
                            : null,
                        onChanged: (s) => courier = s.trim(),
                      ),
                      TextFormField(
                        decoration: InputDecoration(labelText: l.app_tracking),
                        maxLength: 255,
                        onChanged: (s) => tracking = s.trim(),
                      ),
                      TextFormField(
                        decoration: InputDecoration(
                          labelText: l.app_document_type,
                        ),
                        maxLength: 255,
                        onChanged: (s) => kind = s.trim(),
                      ),
                    ] else if (replacement != null)
                      TextFormField(
                        decoration: InputDecoration(
                          labelText: l.intake_link,
                          errorMaxLines: 3,
                        ),
                        maxLength: 2048,
                        keyboardType: TextInputType.url,
                        validator: (s) =>
                            FamilyMemberDraft.validLink((s ?? '').trim())
                            ? null
                            : l.intake_link_invalid,
                        onChanged: (s) => link = s.trim(),
                      )
                    else
                      Text(l.app_delete_confirm(item.reference ?? item.id)),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(l.account_cancel),
                ),
                FilledButton(
                  key: const ValueKey('application-confirm-action'),
                  onPressed: () {
                    if (form.currentState?.validate() != true) return;
                    Navigator.pop<ApplicationActionsEvent>(
                      dialog,
                      delivery != null
                          ? DeliverySubmitted(
                              item.id,
                              delivery,
                              courier: courier,
                              tracking: tracking,
                              documentType: kind,
                            )
                          : replacement != null
                          ? ApplicationLinkSubmitted(item.id, replacement, link)
                          : ApplicationDeletionRequested(item.id),
                    );
                  },
                  child: Text(action),
                ),
              ],
            ),
    ),
  );
  if (context.mounted &&
      result != null &&
      !bloc.isClosed &&
      bloc.files.current) {
    bloc.add(result);
  }
}
