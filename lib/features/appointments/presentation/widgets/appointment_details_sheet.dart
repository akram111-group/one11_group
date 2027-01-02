import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../blocs/appointment_details/appointment_details_bloc.dart';

import '../../domain/entities/appointment.dart';
import '../blocs/appointments/appointments_bloc.dart';
import 'appointments_styles.dart';

class AppointmentDetailsSheet extends StatelessWidget {
  const AppointmentDetailsSheet._(this.request, this.revision);
  final AppointmentDetailsFetchRequested request;
  final int revision;

  /// Resolve an ID against the authorized calendar before requesting details.
  static Future<void> showById(BuildContext context, String id) async {
    final auth = getIt<AuthBloc>();
    if (auth.state != AuthStatus.authenticated) return;
    final revision = auth.revision;
    final request = AppointmentDetailsFetchRequested(
      id: id,
      revision: revision,
    );
    await BaseSheet.show<void>(
      context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => BlocProvider(
        create: (_) => getIt<AppointmentDetailsBloc>()..add(request),
        child: AppointmentDetailsSheet._(request, revision),
      ),
    );
  }

  static Future<void> show(BuildContext context, Appointment event) async {
    final calendar = context.read<AppointmentsBloc>();
    final auth = getIt<AuthBloc>();
    if (auth.state != AuthStatus.authenticated) return;
    final revision = auth.revision;
    final request = AppointmentDetailsFetchRequested(
      id: event.id,
      revision: revision,
      appointment: event,
      calendar: calendar,
    );
    return BaseSheet.show<void>(
      context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => BlocProvider(
        create: (_) => getIt<AppointmentDetailsBloc>()..add(request),
        child: AppointmentDetailsSheet._(request, revision),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = getIt<AuthBloc>();
    final l = context.l10n;
    return Column(
      key: const ValueKey('appointment-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(l.appointments_details, style: context.titleMedium),
              ),
            ),
            const CloseButton(key: ValueKey('appointment-details-close')),
          ],
        ),
        const SizedBox(height: 12),
        BlocBuilder<AuthBloc, AuthStatus>(
          bloc: auth,
          builder: (context, status) {
            if (status != AuthStatus.authenticated ||
                auth.revision != revision) {
              return Text(l.appointments_sign_in);
            }
            return BlocBuilder<AppointmentDetailsBloc, AppointmentDetailsState>(
              builder: (context, state) {
                if (state.failure case ServerFailure(
                  errorCode: ServerErrorCode.notFound,
                )) {
                  return BaseEmptyWidget(message: l.appointments_missing);
                }
                if (state.failure != null) {
                  return BaseErrorWidget(
                    failure: state.failure,
                    onRetry: () =>
                        context.read<AppointmentDetailsBloc>().add(request),
                  );
                }
                final value = state.data;
                if (value == null) {
                  return const Center(
                    child: CircularProgressIndicator.adaptive(),
                  );
                }
                return _content(context, value);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _content(BuildContext context, Appointment value) {
    final locale = AppointmentsStyles.locale(context);
    final l = context.l10n;
    final advisor = value.advisorLabel(locale == 'ar');
    final application = value.subId ?? value.mainId;
    final title = AppointmentsStyles.title(context, value);
    final summary = {
      l.appointments_date: DateFormat.yMMMMEEEEd(
        locale,
      ).format(value.displayStart),
      l.appointments_time: AppointmentsStyles.appointmentTime(
        context,
        value.displayStart,
      ),
      if (value.format case final format?)
        l.booking_method: AppointmentsStyles.meetingType(context, format),
      if (advisor.isNotEmpty) l.appointments_assigned: advisor,
      if (value.status.isNotEmpty)
        l.appointments_status: AppointmentsStyles.status(context, value),
    };
    final fields = {
      if (application != null) l.appointments_application: '#$application',
      ...summary,
      if (advisor.isEmpty)
        l.appointments_assigned: l.appointments_agent_unknown,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: context.colors.outline),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: context.titleMedium),
              for (final field in fields.entries) ...[
                const SizedBox(height: 14),
                Text(
                  field.key,
                  style: context.bodySmall?.copyWith(
                    color: context.colors.accountSupportingText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(field.value, style: context.bodyMedium),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _ShareAppointment(
          revision: revision,
          text: [
            '111 Group · $title',
            '',
            for (final entry in summary.entries) '${entry.key}: ${entry.value}',
          ].join('\n'),
        ),
      ],
    );
  }
}

class _ShareAppointment extends StatefulWidget {
  const _ShareAppointment({required this.text, required this.revision});
  final String text;
  final int revision;

  @override
  State<_ShareAppointment> createState() => _ShareAppointmentState();
}

class _ShareAppointmentState extends State<_ShareAppointment> {
  bool _sharing = false;

  bool get _canShare {
    final auth = getIt<AuthBloc>();
    return auth.state == AuthStatus.authenticated &&
        auth.revision == widget.revision;
  }

  Future<void> _share() async {
    if (_sharing || !_canShare) return;
    setState(() => _sharing = true);
    try {
      await getIt<AppShareUtils>().shareText(context, widget.text);
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          context.l10n.something_went_wrong_message,
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => BaseElevatedButton.primary(
    key: const ValueKey('appointment-share'),
    onPressed: _sharing ? null : _share,
    leading: Icon(
      Theme.of(context).platform == TargetPlatform.iOS
          ? Icons.ios_share_rounded
          : Icons.share_outlined,
      size: 20,
    ),
    label: context.l10n.appointments_share,
  );
}
