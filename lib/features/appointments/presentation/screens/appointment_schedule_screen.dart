import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../applications/data/repositories/application_files.dart';
import '../../data/services/appointments_clock.dart';
import '../../domain/entities/appointment_request.dart';
import '../../domain/entities/appointment_schedule.dart';
import '../../domain/repositories/appointment_booking_repository.dart';
import '../blocs/appointment_schedule/appointment_schedule_bloc.dart';
import '../widgets/appointment_agent_picker.dart';
import '../widgets/appointment_pickers.dart';
import '../widgets/appointments_styles.dart';
import '../widgets/schedule_components.dart';
import 'appointment_booking_screen.dart';
import 'appointment_submitted_screen.dart';

typedef AppointmentBookingPath = ({
  (DateTime, AppointmentRequestResult)? result,
  MeetingType method,
});

class AppointmentScheduleScreen extends StatelessWidget {
  const AppointmentScheduleScreen._(this.selected, this.onSubmitted);
  final DateTime selected;
  final ValueChanged<DateTime> onSubmitted;

  /// A client may switch from the service form to a portal appointment.
  static Future<AppointmentBookingPath?> open(
    BuildContext context, {
    required DateTime selected,
    required ValueChanged<DateTime> onSubmitted,
  }) => Navigator.of(context, rootNavigator: true).push<AppointmentBookingPath>(
    MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) =>
            getIt<AppointmentScheduleBloc>()
              ..add(const ScheduleFetchRequested()),
        child: AppointmentScheduleScreen._(selected, onSubmitted),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AppointmentScheduleBloc>();
    return BlocBuilder<AuthBloc, AuthStatus>(
      bloc: getIt<AuthBloc>(),
      builder: (context, status) {
        final l = context.l10n;
        if (!bloc.repository.current) {
          return Scaffold(
            appBar: AppBar(),
            body: BaseEmptyWidget(message: l.appointments_sign_in),
          );
        }
        return BlocConsumer<AppointmentScheduleBloc, AppointmentScheduleState>(
          listener: (context, state) {
            if (!bloc.repository.current) return;
            if (state
                case ScheduleSubmitted(:final day) ||
                    ScheduleUncertain(:final day)) {
              onSubmitted(day);
            }
          },
          builder: (context, state) => switch (state) {
            ScheduleSubmitted(:final reference) => AppointmentSubmittedScreen(
              reference: reference,
            ),
            ScheduleUncertain() => Scaffold(
              appBar: AppBar(),
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.schedule_uncertain, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(l.booking_return),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ScheduleLoadFailure(:final failure) => Scaffold(
              appBar: AppBar(),
              body: ErrorScrollView(
                error: BaseErrorWidget(
                  failure: failure,
                  onRetry: () => bloc.add(const ScheduleFetchRequested()),
                ),
              ),
            ),
            ScheduleReady(:final options) ||
            ScheduleSending(:final options) => _ScheduleForm(
              options: options,
              selected: selected,
              sending: state is ScheduleSending,
              failure: state is ScheduleReady ? state.failure : null,
            ),
            _ => Scaffold(
              backgroundColor: context.colors.surface,
              body: const SafeArea(
                top: false,
                bottom: false,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _ScheduleHeader(),
                      Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          },
        );
      },
    );
  }
}

class _ScheduleForm extends StatefulWidget {
  const _ScheduleForm({
    required this.options,
    required this.selected,
    required this.sending,
    required this.failure,
  });
  final ScheduleOptions options;
  final DateTime selected;
  final bool sending;
  final Failure? failure;
  @override
  State<_ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends State<_ScheduleForm> {
  final _pickers = AppointmentPickers(getIt<AppointmentsClock>());
  late final _first = TextEditingController(text: widget.options.firstName);
  late final _last = TextEditingController(text: widget.options.lastName);
  late final _email = TextEditingController(text: widget.options.email);
  late final _mobile = TextEditingController(text: widget.options.mobile);
  final _location = TextEditingController(), _notes = TextEditingController();
  MeetingType _method = MeetingType.virtual;
  ScheduleService? _service;
  bool get _direct => widget.options.canLink && _service == null;
  AppointmentBookingRepository get _bookingRepository =>
      context.read<AppointmentScheduleBloc>().repository.booking;
  AppointmentAgent? _agent;
  bool _reviewOpen = false;
  ScheduleCountry? _country;
  DateTime? _date;
  TimeOfDay? _time;
  ApplicationFile? _file;
  bool _picking = false;
  bool get _active =>
      mounted && context.read<AppointmentScheduleBloc>().repository.current;

  @override
  void initState() {
    super.initState();
    if (_pickers.selectable(widget.selected)) _date = widget.selected;
    _matchCountry();
  }

  void _matchCountry() {
    final matches = widget.options.countries.where(
      (c) => c.dial == widget.options.areaCode,
    );
    if (matches.length == 1) _country = matches.first;
  }

  @override
  void dispose() {
    for (final controller in [
      _first,
      _last,
      _email,
      _mobile,
      _location,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validation;
  void _changed([VoidCallback? update]) {
    if (update == null && _validation == null) return;
    setState(() {
      update?.call();
      _validation = null;
    });
  }

  void _error(String message) => setState(() => _validation = message);

  String get _maxMb {
    const mb = 1024 * 1024;
    final max = widget.options.maxBytes;
    return (max / mb).toStringAsFixed(max % mb == 0 ? 0 : 2);
  }

  @override
  void didUpdateWidget(_ScheduleForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options.countries.isEmpty &&
        widget.options.countries.isNotEmpty) {
      _matchCountry();
    }
    if (widget.failure != null && oldWidget.failure == null) {
      final failure = widget.failure;
      final messages = failure is ServerFailure
          ? failure.fieldErrors.values.expand((items) => items)
          : const <String>[];
      _validation = messages.firstOrNull ?? context.l10n.booking_rejected;
    }
  }

  Future<T?> _select<T>({
    required String title,
    required List<T> Function(ScheduleOptions) items,
    required String Function(T) label,
    Widget? leading,
  }) {
    FocusScope.of(context).unfocus();
    final bloc = context.read<AppointmentScheduleBloc>();
    if (widget.options.services.isEmpty) {
      bloc.add(const ScheduleServicesRequested());
    }
    return BaseSheet.show<T>(
      context,
      scrollable: false,
      showDragHandle: true,
      builder: (sheet) =>
          BlocBuilder<AppointmentScheduleBloc, AppointmentScheduleState>(
            bloc: bloc,
            builder: (context, state) {
              if (state is ScheduleReady && state.servicesFailure != null) {
                return BaseErrorWidget(
                  failure: state.servicesFailure!,
                  onRetry: () => bloc.add(const ScheduleServicesRequested()),
                );
              }
              if (state is! ScheduleReady || state.options.services.isEmpty) {
                return const SizedBox(
                  height: 144,
                  child: Center(child: CircularProgressIndicator.adaptive()),
                );
              }
              return SearchableOptionList<T>(
                items: items(state.options),
                header: Text(title, style: context.titleMedium),
                leading: leading,
                searchTerms: (item) => [label(item)],
                itemBuilder: (_, item) => ListTile(
                  title: Text(label(item)),
                  onTap: () => Navigator.pop(sheet, item),
                ),
              );
            },
          ),
    );
  }

  Future<void> _chooseService() async {
    var existing = false, direct = false;
    final l = context.l10n;
    final selected = await _select<ScheduleService>(
      title: l.schedule_choose,
      items: (options) => options.services,
      label: (item) => item.label,
      leading: widget.options.canLink
          ? Builder(
              builder: (sheet) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    key: const ValueKey('schedule-only'),
                    title: Text(l.schedule_direct),
                    onTap: () {
                      direct = true;
                      Navigator.pop(sheet);
                    },
                  ),
                  ListTile(
                    key: const ValueKey('schedule-existing'),
                    title: Text(l.schedule_link),
                    trailing: ScheduleStyles.chevron(context),
                    onTap: () {
                      existing = true;
                      Navigator.pop(sheet);
                    },
                  ),
                ],
              ),
            )
          : null,
    );
    if (!mounted || !_active) return;
    if (existing) {
      Navigator.pop<AppointmentBookingPath>(context, (
        result: null,
        method: _method,
      ));
    } else if (direct) {
      _changed(() => _service = null);
    } else if (selected != null) {
      _changed(() => _service = selected);
    }
  }

  Future<void> _chooseCountry() async {
    final selected = await _select<ScheduleCountry>(
      title: context.l10n.schedule_dial,
      items: (options) => options.countries,
      label: (c) => '${c.name}  +${c.dial}',
    );
    if (_active && selected != null) _changed(() => _country = selected);
  }

  Future<void> _chooseDate() async {
    final date = await _pickers.date(context, _date);
    if (_active && date != null) _changed(() => _date = date);
  }

  Future<void> _chooseTime() async {
    final time = await _pickers.time(context, _date, _time);
    if (_active && time != null) _changed(() => _time = time);
  }

  Future<void> _attach() async {
    if (_picking || widget.sending) return;
    setState(() => _picking = true);
    final max = widget.options.maxBytes;
    try {
      final file = await getIt<ApplicationFilePicker>().pick(maxBytes: max);
      if (_active && file != null) _changed(() => _file = file);
    } on Exception {
      if (mounted && _active) {
        _error(context.l10n.app_file_limit(_maxMb));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickAgent() async {
    if (!_direct || !_active) return;
    FocusScope.of(context).unfocus();
    final choice = await AppointmentAgentPicker.show(
      context,
      repository: _bookingRepository,
      selected: _agent,
      revision: context.read<AppointmentScheduleBloc>().repository.revision,
    );
    if (choice != null && _active) _changed(() => _agent = choice.agent);
  }

  Future<void> _reviewAppointment() async {
    if (!_active || _reviewOpen) return;
    final l = context.l10n;
    final day = _date, time = _time;
    if (day == null || time == null) return _error(l.booking_invalid);
    final request = AppointmentRequest(
      applicationId: null,
      day: day,
      hour: time.hour,
      minute: time.minute,
      type: _method,
      location: _location.text.trim(),
      agent: _agent,
    );
    if (_method == MeetingType.physical && request.location.isEmpty) {
      return _error(l.booking_location_required);
    }
    if (!request.validAt(_pickers.clock.now())) {
      return _error(l.booking_invalid);
    }
    _changed();
    _reviewOpen = true;
    try {
      final result = await AppointmentBookingScreen.open(
        context,
        selected: day,
        direct: (request: request, repository: _bookingRepository),
      );
      if (mounted && result != null && _active) {
        Navigator.pop<AppointmentBookingPath>(context, (
          result: result,
          method: _method,
        ));
      }
    } finally {
      _reviewOpen = false;
    }
  }

  void _send() {
    if (!_active || _picking || widget.sending) return;
    FocusScope.of(context).unfocus();
    final l = context.l10n;
    if (_direct) {
      _reviewAppointment();
      return;
    }
    final service = _service, country = _country, date = _date, time = _time;
    if (service == null ||
        country == null ||
        _first.text.trim().isEmpty ||
        _last.text.trim().isEmpty) {
      return _error(l.schedule_missing);
    }
    final email = _email.text.trim(), mobile = _mobile.text.trim();
    if (!ScheduleRequest.validEmail(email)) {
      return _error(l.invalid_email_message);
    }
    if (!ScheduleRequest.validMobile(mobile)) {
      return _error(l.suggestion_mobile_error);
    }
    if (date == null || time == null) return _error(l.booking_invalid);
    final officeTime = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    final now = _pickers.clock.now();
    if (!ScheduleRequest.validTime(officeTime, now)) {
      return _error(l.booking_invalid);
    }
    final request = ScheduleRequest(
      service: service,
      country: country,
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      email: email,
      mobile: mobile,
      officeTime: officeTime,
      method: _method,
      location: _location.text.trim(),
      notes: _notes.text.trim(),
    );
    if (!request.validFor(widget.options, now)) {
      return _error(l.schedule_contact);
    }
    _changed();
    context.read<AppointmentScheduleBloc>().add(
      ScheduleSubmitRequested(request, _file),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.sending || _picking;
    final viewport = MediaQuery.of(context);
    final compact = viewport.size.height - viewport.viewInsets.bottom < 260;
    return PopScope(
      canPop: !widget.sending,
      child: Scaffold(
        backgroundColor: context.colors.surface,
        body: SafeArea(
          top: false,
          bottom: false,
          child: AbsorbPointer(
            absorbing: busy,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey('schedule-form'),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      children: [const _ScheduleHeader(), _fields(context)],
                    ),
                  ),
                ),
                if (!compact && _validation != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .15,
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(24.wMin, 8, 24.wMin, 0),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _validation!,
                          textAlign: TextAlign.center,
                          style: ScheduleStyles.text(
                            context,
                            ScheduleStyles.input,
                            color: context.colors.error,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (!compact || viewport.viewInsets.bottom == 0)
                  ScheduleFooter(onTap: _send, loading: busy, review: _direct),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(BuildContext context) {
    final l = context.l10n;
    final locale = AppointmentsStyles.locale(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(24.wMin, 0, 24.wMin, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScheduleMethods(
            selected: _method,
            onSelect: (value) => _changed(() => _method = value),
          ),
          ScheduleField(
            l.schedule_service,
            id: 'service',
            onTap: _chooseService,
            value: _direct
                ? l.schedule_direct
                : _service?.label ?? l.schedule_choose,
            trailing: ScheduleStyles.chevron(context),
          ),
          ScheduleField(
            l.schedule_first,
            id: 'first',
            controller: _direct ? null : _first,
            value: _direct ? widget.options.firstName : null,
            onChanged: _changed,
            keyboard: TextInputType.name,
          ),
          ScheduleField(
            l.schedule_last,
            id: 'last',
            controller: _direct ? null : _last,
            value: _direct ? widget.options.lastName : null,
            onChanged: _changed,
            keyboard: TextInputType.name,
          ),
          ScheduleField(
            l.schedule_email,
            id: 'email',
            controller: _direct ? null : _email,
            value: _direct ? widget.options.email : null,
            onChanged: _changed,
            keyboard: TextInputType.emailAddress,
          ),
          if (_direct)
            ScheduleField(
              l.schedule_agent,
              id: 'agent',
              onTap: _pickAgent,
              value: _agent?.name,
              hint: l.booking_any_agent,
              trailing: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          ScheduleField(
            l.schedule_country,
            id: 'country',
            onTap: _direct ? null : _chooseCountry,
            hint: _direct ? '—' : l.schedule_dial,
            value: _direct
                ? (widget.options.areaCode.isEmpty
                      ? null
                      : '+${widget.options.areaCode}')
                : _country == null
                ? null
                : '${_country!.name}  +${_country!.dial}',
            trailing: _direct ? null : ScheduleStyles.chevron(context),
          ),
          ScheduleField(
            l.schedule_mobile,
            id: 'mobile',
            controller: _direct ? null : _mobile,
            value: _direct ? widget.options.mobile : null,
            onChanged: _changed,
            keyboard: TextInputType.phone,
          ),
          if (_method == MeetingType.physical)
            ScheduleField(
              l.booking_location,
              id: 'location',
              controller: _location,
              onChanged: _changed,
            ),
          ScheduleField(
            l.schedule_date,
            id: 'date',
            onTap: _chooseDate,
            value: _date == null
                ? null
                : DateFormat.yMMMEd(locale).format(_date!),
            hint: l.booking_select_date,
          ),
          ScheduleField(
            l.schedule_time,
            id: 'time',
            onTap: _chooseTime,
            value: _time == null
                ? null
                : AppointmentsStyles.time(context, _time!),
            hint: l.booking_select_time,
            trailing: Icon(
              Icons.schedule_rounded,
              size: 20,
              color: context.colors.portalSupportingText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.booking_hours,
            style: ScheduleStyles.text(
              context,
              AppTypography.appointmentsMetadata,
              color: context.colors.secondaryText,
            ),
          ),
          if (!_direct) ...[
            ScheduleField(
              l.schedule_upload,
              id: 'document',
              onTap: _attach,
              value: _file?.name,
              hint: l.app_file_limit(_maxMb),
              trailing: _file == null
                  ? null
                  : IconButton(
                      tooltip: l.intake_remove,
                      icon: const Icon(Icons.close),
                      onPressed: () => _changed(() => _file = null),
                    ),
            ),
            ScheduleField(
              l.schedule_notes,
              id: 'notes',
              controller: _notes,
              onChanged: _changed,
              multiline: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleHeader extends StatelessWidget {
  const _ScheduleHeader();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _banner(context),
      Padding(
        padding: EdgeInsets.fromLTRB(24.wMin, 43.wMin, 24.wMin, 0),
        child: Text(
          context.l10n.schedule_title,
          style: ScheduleStyles.text(
            context,
            AppTypography.portalTitle.copyWith(fontSize: 25.7, height: 1.36),
          ),
        ),
      ),
      const SizedBox(height: 20),
    ],
  );

  Widget _banner(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Stack(
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Assets.icons.png.scheduleColumns.image(
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.wMin, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ScheduleCircle(onTap: () => Navigator.pop(context)),
                ScheduleCircle(
                  support: true,
                  onTap: () => getIt<AppRouter>().push(SupportRoute()),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
