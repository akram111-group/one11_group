import 'dart:async';

import '../../../core/domain/entities/failures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../core/presentation/widgets/base_error_widget.dart';
import '../../../core/utils/ext/build_context_ext.dart';
import '../../../injection.dart';
import '../data/notification_api.dart';
import 'blocs/notifications_list/notifications_list_bloc.dart';
import 'blocs/push/push_bloc.dart';
import 'blocs/unread_count/notification_unread_count_bloc.dart';
import 'notification_widgets.dart';

class InboxList extends StatefulWidget {
  const InboxList({
    super.key,
    required this.push,
    required this.revision,
    required this.feed,
    required this.destination,
    required this.onOpen,
    this.userId,
  });
  final PushBloc push;
  final int revision;
  final int? userId;
  final InboxFeed feed;
  final PushDestination destination;
  final ValueChanged<PushDestination> onOpen;

  @override
  State<InboxList> createState() => _InboxListState();
}

class _InboxListState extends State<InboxList> {
  final _scroll = ScrollController();

  late final NotificationsListBloc _bloc;
  bool? _arabic;
  bool get _valid =>
      mounted &&
      widget.push.auth.state == AuthStatus.authenticated &&
      widget.push.auth.revision == widget.revision;
  bool get _latest => widget.feed == InboxFeed.latest;
  bool get _chat => widget.feed == InboxFeed.chat;
  bool get _communityFeed => widget.feed == InboxFeed.community;

  @override
  void initState() {
    super.initState();
    _bloc = getIt<NotificationsListBloc>(
      param1: NotificationsListScope(
        push: widget.push,
        revision: widget.revision,
        feed: widget.feed,
        destination: widget.destination,
      ),
    );
    if (_latest && widget.push.unreadCount == null) {
      unawaited(widget.push.refreshInbox(reload: false));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    if (_arabic != arabic) {
      _arabic = arabic;
      _bloc.add(NotificationsListStarted(arabic));
    }
  }

  @override
  void dispose() {
    unawaited(_bloc.close());
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<NotificationUnreadCountBloc, NotificationUnreadCountState>(
        bloc: widget.push.unread,
        listenWhen: (old, next) =>
            !_chat &&
            old.reload != next.reload &&
            next.revision == widget.revision,
        listener: (_, _) => _bloc.add(NotificationsRefreshRequested()),
        child: BlocConsumer<NotificationsListBloc, NotificationsListState>(
          bloc: _bloc,
          listener: (context, state) {
            if (!_valid) return;
            if (state.scrollToTop && _scroll.hasClients) _scroll.jumpTo(0);
            if (state.partial) _feedback(context.l10n.notifications_partial);
            if (state.open case final destination?) widget.onOpen(destination);
          },
          builder: _content,
        ),
      );

  Future<void> _pull() => _bloc.refreshFirstPage();
  void _feedback(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _toggle() async {
    final id = widget.userId;
    if (!_valid || id == null || widget.push.busy) return;
    final result = await widget.push.setEnabled(
      id,
      !widget.push.enabledFor(id),
    );
    if (!mounted || !_valid) return;
    final l = context.l10n;
    final message = switch (result) {
      PushResult.denied => l.push_permission_denied,
      PushResult.unavailable => l.push_unavailable,
      PushResult.failed => l.push_update_failed,
      _ => null,
    };
    if (message != null) _feedback(message);
  }

  Widget _latestView(BuildContext context, NotificationsListState state) {
    final rows = state.filtered;
    final current = rows
        .skip(state.offset)
        .take(NotificationsListState.pageSize)
        .toList();
    final canAdvance =
        state.more || rows.length > state.offset + current.length;
    final l = context.l10n;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _pull,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: BlocBuilder<PushBloc, PushState>(
                    bloc: widget.push,
                    builder: (context, registration) {
                      final count = registration.revision == widget.revision
                          ? registration.unreadCount
                          : null;
                      return NotificationHeader(
                        hasItems: state.items.isNotEmpty,
                        count:
                            count ??
                            (state.more || state.page == 0
                                ? null
                                : state.items.where((i) => i.unread).length),
                        unreadOnly: state.unreadOnly,
                        onFilter: state.busy
                            ? null
                            : (value) =>
                                  _bloc.add(NotificationsFilterChanged(value)),
                        enabled: registration.enabledFor(
                          widget.userId,
                          widget.revision,
                        ),
                        onToggle: widget.userId == null || registration.busy
                            ? null
                            : _toggle,
                        toggling: registration.busy,
                        onMarkAll:
                            !state.busy &&
                                (state.items.any((i) => i.unread) ||
                                    state.more && count != 0)
                            ? () => _bloc.add(NotificationsReadAllRequested())
                            : null,
                      );
                    },
                  ),
                ),
                if (state.isMarkingAllAsRead ||
                    state.loading && current.isNotEmpty)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                if (current.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child:
                        state.unreadOnly &&
                            state.failure == null &&
                            !state.loading &&
                            !state.isMarkingAllAsRead
                        ? BaseEmptyWidget(message: l.notifications_none_unread)
                        : _empty(context, state),
                  )
                else ...[
                  if (state.failure != null)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: state.busy
                            ? null
                            : () => _bloc.add(NotificationsRefreshRequested()),
                        child: Text(l.something_went_wrong_message),
                      ),
                    ),
                  if (state.focus != null &&
                      !state.more &&
                      state.items.first.id != state.focus)
                    SliverToBoxAdapter(child: Text(l.notifications_missing)),
                  SliverList.builder(
                    itemCount: current.length,
                    itemBuilder: (context, index) {
                      final item = current[index];
                      return NotificationRow(
                        item: item,
                        divider: index > 0,
                        focused: state.focus != null && state.focus == item.id,
                        saving: state.pendingNotificationIds.contains(item.id),
                        onOpen:
                            state.busy ||
                                item.id == null ||
                                (!item.unread &&
                                    item.destination == PushDestination.latest)
                            ? null
                            : () => _bloc.add(
                                NotificationReadRequested(item, open: true),
                              ),
                        onRead: state.busy || item.id == null || !item.unread
                            ? null
                            : () => _bloc.add(NotificationReadRequested(item)),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        if (current.isNotEmpty)
          NotificationPager(
            page: state.visiblePage + 1,
            previous: state.busy || state.visiblePage == 0
                ? null
                : () => _bloc.add(NotificationsPageChanged(next: false)),
            next: state.busy || !canAdvance
                ? null
                : () => _bloc.add(NotificationsPageChanged(next: true)),
          ),
      ],
    );
  }

  Widget _content(BuildContext context, NotificationsListState state) {
    if (!_valid) return const SizedBox.shrink();
    final l = context.l10n;
    if (_latest) return _latestView(context, state);
    final content = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (_communityFeed && state.joined.isNotEmpty)
          SliverToBoxAdapter(
            child: DropdownButton<int>(
              isExpanded: true,
              value: state.community,
              items: [
                for (final c in state.joined)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      c.label(_arabic!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged:
                  state.loading || state.pendingNotificationIds.isNotEmpty
                  ? null
                  : (id) {
                      if (id != null) {
                        _bloc.add(NotificationsCommunitySelected(id));
                      }
                    },
            ),
          ),
        if (state.items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _empty(context, state),
          )
        else ...[
          if (state.loading)
            const SliverToBoxAdapter(child: LinearProgressIndicator()),
          if (state.failure != null)
            SliverToBoxAdapter(
              child: TextButton(
                onPressed: () => _bloc.add(NotificationsRefreshRequested()),
                child: Text(l.something_went_wrong_message),
              ),
            ),
          if (state.focus != null &&
              !state.more &&
              state.items.first.id != state.focus)
            SliverToBoxAdapter(child: Text(l.notifications_missing)),
          SliverList.builder(
            itemCount: state.items.length,
            itemBuilder: (context, index) => _row(context, index, state),
          ),
          if (state.more)
            SliverToBoxAdapter(
              child: TextButton(
                onPressed:
                    state.loading || state.pendingNotificationIds.isNotEmpty
                    ? null
                    : () => _bloc.add(NotificationsMoreRequested()),
                child: Text(l.home_load_more),
              ),
            ),
        ],
      ],
    );
    return _chat ? content : RefreshIndicator(onRefresh: _pull, child: content);
  }

  Widget _empty(BuildContext context, NotificationsListState state) {
    final l = context.l10n;
    if (state.loading) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }
    if (state.failure case ServerFailure(statusCode: 403) when _chat) {
      return BaseEmptyWidget(message: l.notifications_chat_unavailable);
    }
    if (state.failure != null) {
      return BaseErrorWidget(
        onRetry: () => _bloc.add(NotificationsRefreshRequested()),
      );
    }
    return BaseEmptyWidget(
      message: _communityFeed && state.joined.isEmpty
          ? l.notifications_join
          : state.focus != null
          ? l.notifications_missing
          : l.notifications_empty,
    );
  }

  Widget _row(BuildContext context, int index, NotificationsListState state) {
    final item = state.items[index];
    final locale = MaterialLocalizations.of(context);
    final date = item.createdAt;
    final l = context.l10n;
    final focused = state.focus != null && item.id == state.focus;
    final saving = state.pendingNotificationIds.contains(item.id);
    final actionable = !_chat && item.id != null && !saving && !state.loading;
    final open =
        item.destination != PushDestination.latest &&
        item.destination != PushDestination.chat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.group != null &&
            (index == 0 || state.items[index - 1].group != item.group))
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text(item.group!, style: context.titleMedium),
          ),
        Material(
          color: focused
              ? context.colors.gold500.withValues(alpha: .13)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: actionable && (item.unread || open)
                ? () => _bloc.add(NotificationReadRequested(item, open: true))
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      item.unread
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none,
                      size: 21,
                      color: item.unread
                          ? context.theme.colorScheme.onSurface
                          : context.colors.onSurfaceVariant,
                      semanticLabel: item.unread
                          ? l.notifications_unread
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title.isNotEmpty
                              ? item.title
                              : item.text.isEmpty
                              ? l.push_new
                              : item.text,
                          style: context.bodyMedium?.copyWith(
                            fontWeight: item.unread
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                        if (item.title.isNotEmpty && item.text.isNotEmpty)
                          Text(item.text, style: context.bodyMedium),
                        if (date != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${locale.formatMediumDate(date)} · ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
                              style: context.bodySmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        if (_communityFeed && item.id != null)
                          TextButton.icon(
                            onPressed: actionable
                                ? () =>
                                      _bloc.add(NotificationLikeRequested(item))
                                : null,
                            icon: Icon(
                              item.liked
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 18,
                            ),
                            label: Text(
                              '${item.liked ? l.notifications_unlike : l.notifications_like} (${item.likes})',
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (saving)
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (!_chat && item.unread && item.id != null)
                    IconButton(
                      tooltip: l.notifications_mark_read,
                      icon: const Icon(Icons.done, size: 20),
                      onPressed: actionable
                          ? () => _bloc.add(NotificationReadRequested(item))
                          : null,
                    )
                  else if (open)
                    const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}
