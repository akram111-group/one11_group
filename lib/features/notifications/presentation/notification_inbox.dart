import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../core/presentation/routes/app_router.dart';
import '../../../core/presentation/routes/portal_access_guard.dart';
import '../../../core/utils/ext/build_context_ext.dart';
import '../../../injection.dart';
import '../../account/presentation/blocs/account/account_bloc.dart';
import '../../appointments/presentation/widgets/appointment_details_sheet.dart';
import '../data/notification_api.dart';
import 'blocs/push/push_bloc.dart';
import 'inbox_list.dart';

/// One screen per session. A new notification tap updates the visible feed.
class NotificationInbox extends StatefulWidget {
  const NotificationInbox._({
    required this.push,
    required this.revision,
    required this.destination,
    this.roles,
    this.userId,
  });
  final PushBloc push;
  final int revision;
  final PushDestination destination;
  final Set<String>? roles;
  final int? userId;
  static ValueNotifier<NotificationInbox>? _open;

  static bool canGroup(Set<String> roles) =>
      roles.any(const {'Owner', 'Manager', 'Admin', 'Accounts'}.contains);

  static bool _record(PushDestination destination) =>
      destination.target == NotificationTarget.application ||
      destination.target == NotificationTarget.applicationTasks ||
      destination.target == NotificationTarget.appointments ||
      destination.target == NotificationTarget.appointment;

  static Future<void> _openRecord(
    BuildContext context,
    PushDestination destination,
  ) async {
    if (destination.target == NotificationTarget.appointments) {
      final auth = getIt<AuthBloc>();
      final revision = auth.revision;
      await getIt<PortalAccessGuard>().openTab(context, () {
        if (auth.revision != revision ||
            auth.state != AuthStatus.authenticated) {
          return;
        }
        unawaited(
          getIt<AppRouter>().navigate(
            HomeRoute(
              children: [
                AppointmentsRoute(initialList: true, key: UniqueKey()),
              ],
            ),
          ),
        );
      });
      return;
    }
    final id = destination.id;
    if (id == null) return;
    if (destination.target == NotificationTarget.appointment) {
      await AppointmentDetailsSheet.showById(context, id);
    } else if (destination.target == NotificationTarget.application ||
        destination.target == NotificationTarget.applicationTasks) {
      await getIt<AppRouter>().navigate(
        HomeRoute(
          children: [
            ApplicationsRoute(
              children: [
                const ApplicationsOverviewRoute(),
                ApplicationDetailRoute(
                  applicationId: id,
                  showTasks:
                      destination.target == NotificationTarget.applicationTasks,
                  key: UniqueKey(),
                ),
              ],
            ),
          ],
        ),
      );
    }
  }

  static Future<void> show(
    BuildContext context,
    PushBloc push, {
    PushDestination destination = PushDestination.latest,
    Set<String>? roles,
    int? userId,
  }) async {
    if (push.auth.state != AuthStatus.authenticated) return;
    final revision = push.auth.revision;
    if (destination.generalId case final id?) {
      push.add(GeneralNotificationOpened(revision, id));
    }
    final current = _open;
    final inbox = NotificationInbox._(
      push: push,
      revision: revision,
      destination: destination,
      roles: roles,
      userId: userId,
    );
    if (current != null &&
        current.value.push == push &&
        current.value.revision == revision) {
      current.value = inbox;
      return;
    }
    if (_record(destination)) return _openRecord(context, destination);
    final selection = _open = ValueNotifier(inbox);
    PushDestination? target;
    try {
      target = await Navigator.of(context, rootNavigator: true)
          .push<PushDestination>(
            MaterialPageRoute<PushDestination>(
              settings: const RouteSettings(name: 'notification-inbox'),
              builder: (_) => ValueListenableBuilder<NotificationInbox>(
                valueListenable: selection,
                builder: (_, inbox, _) => inbox,
              ),
            ),
          );
    } finally {
      if (_open == selection) _open = null;
      selection.dispose();
    }
    if (target != null &&
        context.mounted &&
        push.auth.revision == revision &&
        push.auth.state == AuthStatus.authenticated) {
      await _openRecord(context, target);
    }
  }

  @override
  State<NotificationInbox> createState() => _NotificationInboxState();
}

class _NotificationInboxState extends State<NotificationInbox> {
  late final StreamSubscription<AuthStatus> _auth;
  late PushDestination _destination;
  late InboxFeed _feed;
  bool _grouped = false;
  int? _userId;
  int _selection = 0;
  bool get _active =>
      widget.push.auth.state == AuthStatus.authenticated &&
      widget.push.auth.revision == widget.revision;

  @override
  void initState() {
    super.initState();
    _auth = widget.push.auth.stream.listen((_) {
      if (mounted && !_active) {
        setState(() {});
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      }
    });
    _select(widget.destination);
    _userId = widget.userId;
    if (widget.roles != null) {
      _grouped = NotificationInbox.canGroup(widget.roles!);
    }
    if (widget.roles == null || _userId == null) {
      unawaited(_checkRoles());
    }
  }

  Future<void> _checkRoles() async {
    if (!_active) return;
    final account = getIt<AccountBloc>();
    try {
      final completed = account.stream
          .where(
            (state) => state is AccountSuccessful || state is AccountFailure,
          )
          .take(1)
          .drain<void>();
      account.add(AccountRequested());
      await completed;
      if (!mounted || !_active) return;
      if (account.state case AccountSuccessful(data: final value?)) {
        setState(() {
          _grouped = NotificationInbox.canGroup(widget.roles ?? value.roles);
          _userId = value.userId;
        });
      }
    } finally {
      await account.close();
    }
  }

  void _select(PushDestination destination) {
    _destination = destination;
    _selection++;
    _feed = switch (destination.target) {
      NotificationTarget.chat => InboxFeed.chat,
      NotificationTarget.community => InboxFeed.community,
      NotificationTarget.assigned => InboxFeed.assigned,
      _ => InboxFeed.latest,
    };
  }

  @override
  void didUpdateWidget(NotificationInbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (NotificationInbox._record(widget.destination)) {
      final target = widget.destination;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _active && widget.destination == target) _open(target);
      });
    } else {
      _select(widget.destination);
    }
  }

  void _open(PushDestination destination) {
    if (!mounted || !_active) return;
    if (NotificationInbox._record(destination)) {
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, destination);
      }
    } else {
      setState(() => _select(destination));
    }
  }

  @override
  void dispose() {
    unawaited(_auth.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_active) return const SizedBox.shrink();
    final l = context.l10n;
    final labels = {
      InboxFeed.latest: l.notifications_latest,
      InboxFeed.chat: l.notifications_chat,
      InboxFeed.assigned: l.notifications_assigned,
      InboxFeed.community: l.notifications_community,
      if (_grouped) InboxFeed.grouped: l.notifications_grouped,
    };
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('notification-back'),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        icon: CircleAvatar(
                          radius: 20,
                          backgroundColor: context.colors.accountCardSurface,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: context.colors.onSurface,
                            size: 21,
                          ),
                        ),
                      ),
                      const Spacer(),
                      PopupMenuButton<InboxFeed>(
                        key: const ValueKey('notification-feeds'),
                        tooltip: l.notifications_feeds,
                        icon: const Icon(Icons.more_horiz_rounded),
                        initialValue: _feed,
                        itemBuilder: (_) => [
                          for (final entry in labels.entries)
                            PopupMenuItem(
                              value: entry.key,
                              child: Text(entry.value),
                            ),
                        ],
                        onSelected: (feed) {
                          if (!_active || feed == _feed) return;
                          setState(() {
                            _destination = PushDestination.latest;
                            _feed = feed;
                            _selection++;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                if (_feed != InboxFeed.latest)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      12,
                      24,
                      8,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(labels[_feed]!, style: context.titleMedium),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: InboxList(
                      key: ValueKey(_selection),
                      push: widget.push,
                      revision: widget.revision,
                      userId: _userId,
                      feed: _feed,
                      destination: _destination,
                      onOpen: _open,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
