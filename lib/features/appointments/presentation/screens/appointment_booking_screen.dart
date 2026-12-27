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
import '../../../applications/domain/entities/application.dart';
import '../../data/services/appointments_clock.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/appointment_request.dart';
import '../blocs/appointment_booking/appointment_booking_bloc.dart';
import '../blocs/appointment_booking_options/appointment_booking_options_bloc.dart';
import '../widgets/appointments_styles.dart';

class AppointmentBookingScreen extends StatefulWidget {
  const AppointmentBookingScreen._(this.selected, this.original, this.revision);
  final DateTime selected;
  final Appointment? original;
  final int revision;

  static Future<(DateTime, AppointmentRequestResult)?> open(
    BuildContext context, {
    required DateTime selected,
    Appointment? original,
  }) {
    final revision = getIt<AuthBloc>().revision;
    return Navigator.of(
      context,
      rootNavigator: true,
    ).push<(DateTime, AppointmentRequestResult)>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            AppointmentBookingScreen._(selected, original, revision),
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
  final _options = getIt<AppointmentBookingOptionsBloc>();
  final _location = TextEditingController();
  final _scroll = ScrollController();
  ApplicationRecord? _chosen;
  MeetingType _type = MeetingType.virtual;
  DateTime? _day;
  TimeOfDay? _time;
  String? _error;
  bool _review = false, _sending = false;
  bool get _active =>
      _auth.state == AuthStatus.authenticated &&
      _auth.revision == widget.revision;
  DateTime get _now => _clock.now().toUtc().add(AppointmentDates.officeOffset);

  @override
  void initState() {
    super.initState();
    if (_selectable(widget.selected)) _day = widget.selected;
    if (_active) _load();
  }

  void _load() => _options.add(
    AppointmentBookingOptionsFetchRequested(original: widget.original),
  );

  @override
  void dispose() {
    _booking.close();
    _options.close();
    _location.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _selectable(DateTime day) =>
      day.weekday <= DateTime.friday &&
      DateTime.utc(day.year, day.month, day.day, 18).isAfter(_now);

  Future<void> _datePicker() async {
    final today = AppointmentDates.day(_now);
    var first = today;
    while (!_selectable(first)) {
      first = first.add(const Duration(days: 1));
    }
    final day = await showDatePicker(
      context: context,
      currentDate: today,
      firstDate: first,
      initialDate: _day != null && _selectable(_day!) ? _day : first,
      lastDate: DateTime(9999, 12, 31),
      selectableDayPredicate: _selectable,
    );
    if (day != null && mounted && _active) {
      setState(() {
        _day = AppointmentDates.day(day);
        _error = null;
      });
    }
  }

  Future<void> _timePicker() async {
    final now = _now;
    // Start on the next whole office hour for same-day requests.
    final hour = _day != null && AppointmentDates.sameDay(_day!, now)
        ? (now.hour + 1).clamp(10, 18)
        : 10;
    final value = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay(hour: hour, minute: 0),
      helpText: context.l10n.appointments_time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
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
  String _hours(DateTime time) =>
      DateFormat.Hm(AppointmentsStyles.locale(context)).format(time);

  void _setReview(bool review, {String? error}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _review = review;
      _error = error;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _proceed(ApplicationRecord app, {required bool send}) {
    if (send != _review) return;
    if (_sending || !_active || _day == null || _time == null) return;
    final l = context.l10n;
    final appId = int.tryParse(app.id);
    if (appId == null) {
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
      :final day,
    )) {
      if (outcome == AppointmentRequestResult.rejected) {
        _setReview(false, error: l.booking_rejected);
        return;
      }
      Navigator.of(context).pop((day, outcome));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocListener<AppointmentBookingBloc, AppointmentBookingState>(
      bloc: _booking,
      listener: _onResult,
      child: BlocBuilder<AuthBloc, AuthStatus>(
        bloc: _auth,
        builder: (context, status) => PopScope(
          canPop: !_active || !_sending,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: _active && _sending ? null : const CloseButton(),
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
                        final apps = state.data;
                        if (apps == null) {
                          return const Center(
                            child: CircularProgressIndicator.adaptive(),
                          );
                        }
                        if (apps.isEmpty) {
                          return BaseEmptyWidget(message: l.booking_no_apps);
                        }
                        return Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: SingleChildScrollView(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(
                                22,
                                12,
                                22,
                                32,
                              ),
                              child: _form(apps),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(List<ApplicationRecord> apps) {
    final l = context.l10n;
    final reviewing = _review;
    final app = apps.length == 1 ? apps.single : _chosen;
    final original = widget.original;
    final time = _time;
    final day = _day;
    final timeText = time == null
        ? l.booking_select_time
        : _hours(DateTime.utc(2000, 1, 1, time.hour, time.minute));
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
            '${_date(original.displayStart)} · ${_hours(original.displayStart)}',
          ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            original == null ? l.booking_pending_hint : l.booking_change_hint,
            style: context.bodyMedium,
          ),
        ),
        if (apps.length == 1 || _review)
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
        BaseElevatedButton(
          key: ValueKey(_review ? 'booking-send' : 'booking-review'),
          loading: _sending,
          onPressed: app == null || day == null || time == null
              ? null
              : () => _proceed(app, send: reviewing),
          label: _review ? l.booking_send : l.booking_review,
        ),
        if (_review)
          TextButton(
            key: const ValueKey('booking-edit'),
            onPressed: _sending ? null : () => _setReview(false),
            child: Text(l.booking_edit),
          ),
      ],
    );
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
