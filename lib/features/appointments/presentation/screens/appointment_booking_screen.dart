import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../../account/domain/entities/account_overview.dart';
import '../../../applications/domain/entities/application.dart';
import '../../data/services/appointments_clock.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/appointment_request.dart';
import '../../domain/repositories/appointment_booking_repository.dart';
import '../blocs/appointment_booking/appointment_booking_bloc.dart';
import '../blocs/appointment_booking_options/appointment_booking_options_bloc.dart';
import '../widgets/appointments_styles.dart';
import '../widgets/appointment_agent_picker.dart';
import '../widgets/appointment_pickers.dart';
import '../widgets/schedule_components.dart';
import 'appointment_submitted_screen.dart';

typedef DirectBookingDraft = ({
  AppointmentRequest request,
  AppointmentBookingRepository repository,
});

class AppointmentBookingScreen extends StatefulWidget {
  const AppointmentBookingScreen._(
    this.selected,
    this.original,
    this.revision,
    this.applicationId,
    this.direct,
    this.method,
  );
  final DirectBookingDraft? direct;
  final MeetingType method;
  final String? applicationId;
  final DateTime selected;
  final Appointment? original;
  final int revision;

  static Future<(DateTime, AppointmentRequestResult)?> open(
    BuildContext context, {
    required DateTime selected,
    Appointment? original,
    String? applicationId,
    DirectBookingDraft? direct,
    MeetingType method = MeetingType.virtual,
  }) {
    assert(direct == null || (original == null && applicationId == null));
    final revision = getIt<AuthBloc>().revision;
    return Navigator.of(
      context,
      rootNavigator: true,
    ).push<(DateTime, AppointmentRequestResult)>(
      MaterialPageRoute(
        builder: (_) => AppointmentBookingScreen._(
          selected,
          original,
          revision,
          applicationId,
          direct,
          method,
        ),
      ),
    );
  }

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  final _auth = getIt<AuthBloc>();
  final _clock = getIt<AppointmentsClock>();
  late final _booking = getIt<AppointmentBookingBloc>(
    param1: _options.appointmentBookingRepository,
  );
  late final _options = widget.direct == null
      ? getIt<AppointmentBookingOptionsBloc>()
      : AppointmentBookingOptionsBloc(
          appointmentBookingRepository: widget.direct!.repository,
        );
  final _location = TextEditingController();
  final _scroll = ScrollController();
  ApplicationRecord? _chosen;
  late MeetingType _type = widget.method;
  DateTime? _day;
  TimeOfDay? _time;
  String? _error;
  bool _review = false, _sending = false;
  AppointmentAgent? _agent;
  bool get _active =>
      _auth.state == AuthStatus.authenticated &&
      _auth.revision == widget.revision;
  late final _pickers = AppointmentPickers(_clock);

  @override
  void initState() {
    super.initState();
    if (_pickers.selectable(widget.selected)) _day = widget.selected;
    if (widget.direct case final draft?) {
      final request = draft.request;
      _review = true;
      _day = request.day;
      _time = TimeOfDay(hour: request.hour, minute: request.minute);
      _type = request.type;
      _location.text = request.location;
      _agent = request.agent;
    }
    if (_active) _load();
  }

  void _load() => _options.add(
    AppointmentBookingOptionsFetchRequested(
      original: widget.original,
      direct: widget.direct != null,
    ),
  );

  @override
  void dispose() {
    _booking.close();
    _options.close();
    _location.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _datePicker() async {
    final day = await _pickers.date(context, _day);
    if (day != null && mounted && _active) {
      setState(() {
        _day = day;
        _error = null;
      });
    }
  }

  Future<void> _timePicker() async {
    final value = await _pickers.time(context, _day, _time);
    if (value != null && mounted && _active) {
      setState(() {
        _time = value;
        _error = null;
      });
    }
  }

  String _appName(ApplicationRecord app) =>
      '${app.reference ?? app.id} · ${app.label(AppointmentsStyles.locale(context) == 'ar')}';

  String _method(MeetingType type) => switch (type) {
    MeetingType.virtual => context.l10n.appointments_video,
    MeetingType.physical => context.l10n.appointments_office,
    MeetingType.phone => context.l10n.booking_phone,
  };

  String _date(DateTime day) =>
      DateFormat.yMMMEd(AppointmentsStyles.locale(context)).format(day);

  void _setReview(bool review, {String? error}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _review = widget.direct != null || review;
      _error = error;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _proceed(ApplicationRecord? app, {required bool send}) {
    if (send != _review) return;
    if (_sending || !_active || _day == null || _time == null) return;
    final l = context.l10n;
    final appId = app == null ? null : int.tryParse(app.id);
    if (widget.direct == null && appId == null) {
      _setReview(false, error: l.booking_changed);
      return;
    }
    final request = AppointmentRequest(
      applicationId: appId,
      day: _day!,
      hour: _time!.hour,
      minute: _time!.minute,
      type: _type,
      location: _location.text.trim(),
      original: widget.original,
      agent: _agent,
    );
    if (_type == MeetingType.physical && request.location.isEmpty) {
      _setReview(false, error: l.booking_location_required);
      return;
    }
    if (!request.validAt(_clock.now())) {
      final original = widget.original;
      _setReview(
        false,
        error: original != null && !original.canRequestChange(_clock.now())
            ? l.booking_changed
            : original != null && original.startsAtUtc == request.startsAtUtc
            ? l.booking_same
            : l.booking_invalid,
      );
      return;
    }
    if (!_review) {
      _setReview(true);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    _booking.add(AppointmentBookingSubmitted(request: request));
  }

  void _onResult(BuildContext context, AppointmentBookingState state) {
    if (state is AppointmentBookingLoading || !_active) return;
    final l = context.l10n;
    setState(() => _sending = false);
    if (state case AppointmentBookingFailure(:final failure)) {
      final message = switch (failure) {
        ServerFailure(errorCode: ServerErrorCode.notFound) => l.booking_changed,
        ServerFailure(errorCode: ServerErrorCode.wrongInput) =>
          l.booking_invalid,
        _ => failure.localizedMessage(context),
      };
      _setReview(false, error: message);
    } else if (state case AppointmentBookingSuccessful(
      data: final outcome?,
      :final request,
    )) {
      if (outcome == AppointmentRequestResult.rejected) {
        _setReview(false, error: l.booking_rejected);
        return;
      }
      if (outcome == AppointmentRequestResult.uncertain) {
        Navigator.of(context).pop((request.day, outcome));
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: _auth,
    builder: (context, status) =>
        BlocConsumer<AppointmentBookingBloc, AppointmentBookingState>(
          bloc: _booking,
          listener: _onResult,
          builder: _bookingPage,
        ),
  );

  Widget _bookingPage(BuildContext context, AppointmentBookingState state) {
    if (state case AppointmentBookingSuccessful(
      data: AppointmentRequestResult.submitted,
      :final request,
    ) when _active) {
      return _confirmation(request);
    }
    final l = context.l10n;
    return PopScope(
      canPop: !_active || !_sending,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: _active && _sending ? null : const BackButton(),
          title: Text(
            _review
                ? l.booking_review
                : widget.original == null
                ? l.booking_request
                : l.booking_change,
            style: context.titleMedium,
            maxLines: 2,
          ),
        ),
        body: SafeArea(
          child: !_active
              ? BaseEmptyWidget(message: l.appointments_sign_in)
              : BlocBuilder<
                  AppointmentBookingOptionsBloc,
                  AppointmentBookingOptionsState
                >(
                  bloc: _options,
                  builder: (context, state) {
                    if (state is AppointmentBookingOptionsFailure) {
                      return ErrorScrollView(
                        error: BaseErrorWidget(
                          failure: state.failure,
                          onRetry: _load,
                        ),
                      );
                    }
                    final apps = widget.applicationId == null
                        ? state.data
                        : state.data
                              ?.where((item) => item.id == widget.applicationId)
                              .toList();
                    if (apps == null) {
                      return const Center(
                        child: CircularProgressIndicator.adaptive(),
                      );
                    }
                    final client = state is AppointmentBookingDirectReady
                        ? state.client
                        : null;
                    if (apps.isEmpty && client == null) {
                      return BaseEmptyWidget(message: l.booking_no_apps);
                    }
                    return Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: SingleChildScrollView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                          child: _form(apps, client),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _confirmation(AppointmentRequest request) {
    final l = context.l10n;
    void finish() {
      if (ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(
          context,
        ).pop((request.day, AppointmentRequestResult.submitted));
      }
    }

    // A system back action must also dismiss the underlying appointment-only form.
    return PopScope<(DateTime, AppointmentRequestResult)>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) finish();
      },
      child: AppointmentSubmittedScreen.booking(
        onClose: finish,
        actionLabel: widget.applicationId == null
            ? l.booking_return
            : l.schedule_view,
        details: [
          (l.appointments_date, _date(request.day)),
          (
            l.appointments_time,
            AppointmentsStyles.appointmentTime(context, request.officeTime),
          ),
          (l.booking_method, _method(request.type)),
          if (request.type == MeetingType.physical)
            (l.booking_location, request.location),
          (l.schedule_agent, request.agent?.name ?? l.booking_any_agent),
        ],
      ),
    );
  }

  Widget _form(List<ApplicationRecord> apps, AccountOverview? client) {
    final l = context.l10n;
    final reviewing = _review;
    final app = apps.length == 1 ? apps.single : _chosen;
    final original = widget.original;
    final time = _time;
    final day = _day;
    final timeText = time == null
        ? l.booking_select_time
        : AppointmentsStyles.time(context, time);
    return Column(
      key: const ValueKey('booking-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (original != null)
          _field(
            l.booking_current,
            '${_date(original.displayStart)} · ${AppointmentsStyles.appointmentTime(context, original.displayStart)}',
          ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            widget.direct != null
                ? l.booking_direct_hint
                : original == null
                ? l.booking_pending_hint
                : l.booking_change_hint,
            style: context.bodyMedium,
          ),
        ),
        if (client != null)
          _field(
            l.booking_contact,
            [
              client.name,
              client.email,
              client.mobile,
            ].where((v) => v.isNotEmpty).join('\n'),
          )
        else if (apps.length == 1 || _review)
          _field(l.appointments_application, _appName(app!))
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.booking_choose_app, style: context.titleSmall),
              RadioGroup<ApplicationRecord>(
                groupValue: app,
                onChanged: (item) => setState(() => _chosen = item),
                child: Column(
                  children: [
                    for (final item in apps)
                      RadioListTile<ApplicationRecord>(
                        key: ValueKey('booking-application-${item.id}'),
                        value: item,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_appName(item), style: context.bodyMedium),
                      ),
                  ],
                ),
              ),
            ],
          ),
        if (_review) ...[
          _field(l.appointments_date, _date(day!)),
          _field(l.appointments_time, timeText),
          _field(l.booking_method, _method(_type)),
          if (_type == MeetingType.physical)
            _field(l.booking_location, _location.text.trim()),
        ] else ...[
          Text(l.booking_method, style: context.titleSmall),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final type in MeetingType.values)
                ChoiceChip(
                  key: ValueKey('booking-${type.name}'),
                  selected: _type == type,
                  onSelected: (_) => setState(() {
                    _type = type;
                    _error = null;
                  }),
                  label: Text(_method(type)),
                ),
            ],
          ),
          if (_type == MeetingType.physical)
            TextField(
              key: const ValueKey('booking-location'),
              controller: _location,
              decoration: InputDecoration(labelText: l.booking_location),
              textInputAction: TextInputAction.done,
            ),
          Text(l.booking_hours, style: context.bodyMedium),
          _picker(
            'booking-date',
            Icons.calendar_today_outlined,
            l.appointments_date,
            day == null ? l.booking_select_date : _date(day),
            _datePicker,
          ),
          _picker(
            'booking-time',
            Icons.access_time,
            l.appointments_time,
            timeText,
            _timePicker,
          ),
        ],
        if (_review)
          _field(l.schedule_agent, _agentName)
        else
          ScheduleField(
            l.schedule_agent,
            id: 'agent',
            value: _agentName,
            onTap: _pickAgent,
            trailing: ScheduleStyles.chevron(context),
          ),
        BaseElevatedButton(
          key: ValueKey(_review ? 'booking-send' : 'booking-review'),
          loading: _sending,
          onPressed:
              (app == null && client == null) || day == null || time == null
              ? null
              : () => _proceed(app, send: reviewing),
          label: _review ? l.booking_send : l.booking_review,
        ),
        if (_review)
          TextButton(
            key: const ValueKey('booking-edit'),
            onPressed: _sending
                ? null
                : () {
                    if (widget.direct != null) {
                      Navigator.of(context).pop();
                    } else {
                      _setReview(false);
                    }
                  },
            child: Text(l.booking_edit),
          ),
      ],
    );
  }

  String get _agentName => _agent?.name ?? context.l10n.booking_any_agent;

  Future<void> _pickAgent() async {
    if (!_active || _sending) return;
    final choice = await AppointmentAgentPicker.show(
      context,
      repository: _options.appointmentBookingRepository,
      selected: _agent,
      revision: widget.revision,
    );
    if (!mounted || !_active || choice == null) return;
    setState(() => _agent = choice.agent);
  }

  Widget _field(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(
        label,
        style: context.bodySmall?.copyWith(
          color: context.colors.accountSupportingText,
        ),
      ),
      Text(value, style: context.titleSmall),
    ],
  );

  Widget _picker(
    String key,
    IconData icon,
    String title,
    String value,
    VoidCallback select,
  ) => ListTile(
    key: ValueKey(key),
    onTap: select,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: context.colors.outline),
    ),
    leading: Icon(icon),
    title: Text(title, style: context.bodySmall),
    subtitle: Text(value, style: context.titleSmall),
    trailing: const Icon(Icons.chevron_right),
  );
}
