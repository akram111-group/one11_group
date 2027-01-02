import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/appointment_request.dart';
import '../blocs/appointments/appointments_bloc.dart';
import '../widgets/appointment_calendar.dart';
import '../widgets/appointment_details_sheet.dart';
import '../widgets/appointment_item.dart';
import '../widgets/appointments_header.dart';
import '../widgets/appointments_list.dart';
import '../widgets/appointments_styles.dart';
import '../widgets/appointments_view_tabs.dart';
import 'appointment_booking_screen.dart';
import 'appointment_schedule_screen.dart';

@RoutePage()
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({this.initialList = false, super.key});
  final bool initialList;
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late bool _listView = widget.initialList;
  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    final auth = getIt<AuthBloc>();
    if (auth.state != AuthStatus.unknown) return;
    try {
      await auth.restore();
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    builder: (context, status) {
      final guest = status != AuthStatus.authenticated;
      return BlocProvider(
        key: ValueKey('${status.name}-${getIt<AuthBloc>().revision}'),
        create: (_) {
          final bloc = getIt<AppointmentsBloc>()
            ..add(AppointmentsStarted(authenticated: !guest));
          if (_listView) bloc.add(AppointmentsListRequested());
          return bloc;
        },
        child: _AppointmentsView(
          guest: guest,
          listView: _listView,
          onViewChanged: (value) => setState(() => _listView = value),
        ),
      );
    },
  );
}

class _AppointmentsView extends StatefulWidget {
  const _AppointmentsView({
    required this.guest,
    required this.listView,
    required this.onViewChanged,
  });
  final bool guest, listView;
  final ValueChanged<bool> onViewChanged;
  @override
  State<_AppointmentsView> createState() => _AppointmentsViewState();
}

class _AppointmentsViewState extends State<_AppointmentsView>
    with WidgetsBindingObserver {
  final _calendarScroll = ScrollController(), _listScroll = ScrollController();
  bool _signingIn = false;
  bool _detailsOpen = false;

  Future<void> _openDetails(Appointment event) async {
    if (_detailsOpen || widget.guest) return;
    _detailsOpen = true;
    try {
      await AppointmentDetailsSheet.show(context, event);
    } finally {
      _detailsOpen = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _calendarScroll.dispose();
    _listScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppointmentsBloc>().add(AppointmentsTodayUpdated());
    }
  }

  bool _booking = false;

  Future<void> _book() async {
    if (widget.guest) return _signIn();
    if (_booking) return;
    _booking = true;
    final calendar = context.read<AppointmentsBloc>();
    try {
      final revision = getIt<AuthBloc>().revision;
      final path = await AppointmentScheduleScreen.open(
        context,
        selected: calendar.state.selectedDay,
        onSubmitted: (day) {
          if (mounted) {
            if (widget.listView) _view(false);
            calendar.add(AppointmentsDayRequested(day));
          }
        },
      );
      if (!mounted || path == null || getIt<AuthBloc>().revision != revision) {
        return;
      }
      final result =
          path.result ??
          await AppointmentBookingScreen.open(
            context,
            selected: calendar.state.selectedDay,
            method: path.method,
          );
      if (mounted && result != null && getIt<AuthBloc>().revision == revision) {
        final (day, outcome) = result;
        final l = context.l10n;
        if (outcome == AppointmentRequestResult.uncertain) {
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              content: Text(l.booking_uncertain),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.booking_return),
                ),
              ],
            ),
          );
        }
        if (mounted) calendar.add(AppointmentsDayRequested(day));
      }
    } finally {
      _booking = false;
    }
  }

  void _view(bool list) {
    if (list == widget.listView) return;
    widget.onViewChanged(list);
    context.read<AppointmentsBloc>().add(AppointmentsTodayUpdated());
    if (list) context.read<AppointmentsBloc>().add(AppointmentsListRequested());
  }

  Future<void> _signIn() async {
    if (_signingIn) return;
    _signingIn = true;
    final router = context.router.root;
    try {
      await router.push(SignInRoute(onAuthenticated: () => router.maybePop()));
    } finally {
      _signingIn = false;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AppointmentsBloc, AppointmentsState>(
    listenWhen: (previous, state) =>
        previous.calendar.runtimeType != state.calendar.runtimeType ||
        previous.day.runtimeType != state.day.runtimeType ||
        previous.list.runtimeType != state.list.runtimeType,
    listener: (context, state) {
      final failure = widget.listView
          ? (state.list is AppointmentFailure && state.list.data != null
                ? state.list.failure
                : null)
          : state.calendar is AppointmentFailure && state.calendar.data != null
          ? state.calendar.failure
          : state.day is AppointmentFailure && state.day.data != null
          ? state.day.failure
          : null;
      if (failure != null) {
        getIt<NavigationService>().showMessage(
          failure.localizedMessage(context),
        );
      }
    },
    builder: (context, state) {
      final request = widget.listView ? state.list : state.calendar;
      final failed =
          !widget.guest &&
          request is AppointmentFailure &&
          request.data == null;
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
          key: const ValueKey('appointments-screen'),
          color: context.colors.surface,
          child: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: RefreshIndicator(
                  onRefresh: () async {
                    final bloc = context.read<AppointmentsBloc>();
                    final list = widget.listView;
                    if (widget.guest ||
                        (list && bloc.state.list is AppointmentLoading)) {
                      return;
                    }
                    final refreshed = bloc.stream
                        .map((state) => list ? state.list : state.calendar)
                        .skipWhile((section) => section is! AppointmentLoading)
                        .where((section) => section is! AppointmentLoading)
                        .take(1)
                        .drain<void>();
                    bloc.add(
                      list
                          ? AppointmentsListRequested(refresh: true)
                          : AppointmentsRefreshRequested(),
                    );
                    await refreshed;
                  },
                  child: CustomScrollView(
                    key: PageStorageKey(
                      widget.listView
                          ? 'appointments-list-scroll'
                          : 'appointments-scroll',
                    ),
                    controller: widget.listView ? _listScroll : _calendarScroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: AppointmentsHeader(onBook: _book),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            24.0.wMin,
                            18.0.hMax,
                            24.0.wMin,
                            0,
                          ),
                          child: AppointmentsViewTabs(
                            listView: widget.listView,
                            onChanged: _view,
                          ),
                        ),
                      ),
                      if (!failed && state.calendar.data?.partial == true)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              24.wMin,
                              16,
                              24.wMin,
                              0,
                            ),
                            child: Text(
                              context.l10n.appointments_partial,
                              textAlign: TextAlign.center,
                              style: context.bodyMedium,
                            ),
                          ),
                        ),
                      if (failed)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: BaseErrorWidget(
                            failure: request.failure,
                            onRetry: widget.listView
                                ? () => context.read<AppointmentsBloc>().add(
                                    AppointmentsListRequested(),
                                  )
                                : () => context.read<AppointmentsBloc>().add(
                                    AppointmentsRefreshRequested(),
                                  ),
                          ),
                        )
                      else if (widget.listView &&
                          !widget.guest &&
                          state.list.data?.isEmpty == true)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: MediaQuery.paddingOf(context).bottom,
                            ),
                            child: BaseEmptyWidget(
                              message: context.l10n.appointments_list_empty,
                            ),
                          ),
                        )
                      else
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              24.0.wMin,
                              (widget.listView ? 18.0 : 14.0).hMax,
                              24.0.wMin,
                              24.0.hMax + MediaQuery.paddingOf(context).bottom,
                            ),
                            child: widget.listView
                                ? _list(context, state)
                                : _calendar(context, state),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget _guest(BuildContext context) => BaseEmptyWidget(
    message: context.l10n.appointments_sign_in,
    action: TextButton(
      key: const ValueKey('appointments-sign-in'),
      onPressed: _signIn,
      child: Text(context.l10n.appointments_sign_in_action),
    ),
  );
  Widget _list(BuildContext context, AppointmentsState state) {
    if (widget.guest) return _guest(context);
    if (state.list.data != null) {
      return AppointmentsList(
        items: state.list.data!,
        nowUtc: state.nowUtc,
        onSelected: _openDetails,
      );
    }

    return const ListSkeleton();
  }

  Widget _calendar(BuildContext context, AppointmentsState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppointmentCalendar(
        state: state,
        onMonth: (value) => context.read<AppointmentsBloc>().add(
          AppointmentsMonthChanged(value),
        ),
        onDay: (value) => context.read<AppointmentsBloc>().add(
          AppointmentsDaySelected(value),
        ),
      ),
      if (state.calendar is AppointmentLoading && state.calendar.data == null)
        const LinearProgressIndicator(minHeight: 2),

      SizedBox(height: 16.0.hMax),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
        child: Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            AppointmentsStyles.selectedDay(context, state.selectedDay),
            key: const ValueKey('appointments-selected-date'),
            style: AppointmentsStyles.text(
              context,
              AppTypography.appointmentsDateHeading,
              color: context.colors.portalSupportingText,
            ),
          ),
        ),
      ),
      SizedBox(height: 8.0.hMax),
      _day(context, state),
    ],
  );
  Widget _day(BuildContext context, AppointmentsState state) {
    if (widget.guest) return _guest(context);
    final items = state.day.data;
    if (items != null) {
      if (items.isEmpty) {
        return BaseEmptyWidget(message: context.l10n.appointments_empty);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0) SizedBox(height: 10.0.hMax),
            AppointmentItem(
              appointment: items[index],
              onSelected: () => _openDetails(items[index]),
            ),
          ],
        ],
      );
    }
    if (state.day is AppointmentFailure) {
      return BaseErrorWidget(
        failure: state.day.failure,
        onRetry: () => context.read<AppointmentsBloc>().add(
          AppointmentsDayRetryRequested(),
        ),
      );
    }
    if (state.calendar is AppointmentFailure) {
      return const SizedBox.shrink();
    }
    return const ListSkeleton(count: 1);
  }
}
