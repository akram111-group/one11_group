import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../core/presentation/widgets/base_error_widget.dart';
import '../../../core/utils/ext/build_context_ext.dart';
import '../../../injection.dart';
import '../../community/domain/entities/community_overview.dart';
import '../../community/domain/repositories/community_browse_repository.dart';
import '../data/notification_api.dart';
import 'push_controller.dart';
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
  final PushController push;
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
  final _items = <InboxItem>[];
  final _saving = <String>{};
  List<BrowsableCommunity> _joined = [];
  int? _community;
  bool? _arabic;
  int _request = 0, _page = 0;
  bool _loading = false, _more = false, _deferred = false;
  Object? _failure;
  String? _focus;
  bool get _valid =>
      mounted &&
      widget.push.auth.state == AuthStatus.authenticated &&
      widget.push.auth.revision == widget.revision;
  bool get _communityFeed => widget.feed == InboxFeed.community;
  bool _unreadOnly = false, _markingAll = false;
  static const _pageSize = 4;
  int _visiblePage = 0;
  int get _offset => _visiblePage * _pageSize;
  bool get _latest => widget.feed == InboxFeed.latest;
  bool get _busy => _loading || _markingAll || _saving.isNotEmpty;
  List<InboxItem> get _filtered =>
      _unreadOnly ? _items.where((i) => i.unread).toList() : _items;
  bool get _chat => widget.feed == InboxFeed.chat;

  @override
  void initState() {
    super.initState();
    _focus = widget.destination.id;
    _community = widget.destination.communityId;
    if (!_chat) widget.push.inboxRefresh.addListener(_refresh);
    if (_latest && widget.push.unreadCount == null) {
      unawaited(widget.push.refreshInbox(reload: false));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    if (arabic != _arabic) {
      _arabic = arabic;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    if (!_chat) widget.push.inboxRefresh.removeListener(_refresh);
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (_saving.isNotEmpty || _markingAll) {
      _deferred = true;
    } else {
      unawaited(_load());
    }
  }

  Future<void> _pull() async {
    unawaited(widget.push.refreshInbox(reload: false));
    if (!_busy) await _load();
  }

  Future<void> _load({bool append = false}) async {
    if (!_valid || (append && (_loading || !_more))) return;
    final request = ++_request;
    bool current() => _valid && _request == request;
    setState(() {
      _failure = null;
      _loading = true;
    });
    try {
      if (_communityFeed && !append) {
        final membership = await getIt<CommunityBrowseRepository>()
            .getOverview();
        if (!current()) return;
        final overview = membership.fold(
          (_) => throw const FormatException('Membership unavailable'),
          (v) => v,
        );
        _joined = overview.communities
            .where((c) => overview.joinedIds.contains(c.id))
            .toList();
        if (!_joined.any((c) => c.id == _community)) {
          _community =
              _joined.where((c) => c.id == overview.activeId).firstOrNull?.id ??
              _joined.firstOrNull?.id;
        }
        if (_community == null) {
          _items.clear();
          _more = false;
          _page = 0;
          return;
        }
      }
      final loaded = append ? [..._items] : <InboxItem>[];
      final ids = loaded.map((e) => e.id).whereType<String>().toSet();
      var page = append ? _page : 0;
      var more = false;
      // A push may reference an older announcement. Bound the automatic
      // lookup and keep Load more available for the remaining pages.
      do {
        final result = await widget.push.api.page(
          widget.revision,
          widget.feed,
          page: ++page,
          communityId: _community,
          arabic: _arabic!,
        );
        if (!current()) return;
        final previous = loaded.length;
        loaded.addAll(
          result.items.where((item) => item.id == null || ids.add(item.id!)),
        );
        more = result.hasMore && loaded.length > previous;
      } while (more &&
          ((_focus != null && !ids.contains(_focus) && page < 5) ||
              (_latest &&
                  !append &&
                  (_unreadOnly
                      ? !loaded.any((item) => item.unread)
                      : loaded.length < _pageSize))));

      final index = loaded.indexWhere((e) => _focus != null && e.id == _focus);
      if (index > 0) loaded.insert(0, loaded.removeAt(index));
      _items
        ..clear()
        ..addAll(loaded);
      if (_latest && !append) {
        _visiblePage = 0;
      }
      _page = page;
      _more = more;
      if (_focus != null && _scroll.hasClients) _scroll.jumpTo(0);
    } on Exception catch (e) {
      if (!current()) return;
      _failure = e;
      if (!append &&
          (_communityFeed ||
              e is DioException &&
                  [401, 403].contains(e.response?.statusCode))) {
        _items.clear();
        _page = 0;
        _more = false;
      }
    } finally {
      if (current()) setState(() => _loading = false);
    }
  }

  Future<void> _act(
    InboxItem item, {
    bool like = false,
    bool readOnly = false,
  }) async {
    final id = item.id;
    if (!_valid || _chat || _loading || id == null || !_saving.add(id)) return;
    setState(() => _failure = null);
    try {
      if (like || item.unread) {
        final api = widget.push.api;
        final updated = like
            ? await api.toggleLike(widget.revision, item, arabic: _arabic!)
            : await api.markRead(
                widget.revision,
                widget.feed,
                item,
                arabic: _arabic!,
              );
        if (!_valid) return;
        final index = _items.indexOf(item);
        if (index >= 0) _items[index] = updated;
        if (!like) unawaited(widget.push.refreshInbox(reload: false));
        if (_latest && _unreadOnly && _filtered.length <= _offset) {
          if (_more) await _findPage(_offset);
          if (!_valid) return;
          if (_visiblePage > 0 && _filtered.length <= _offset) {
            _visiblePage--;
          }
        }
      }
      if (!like &&
          !readOnly &&
          _valid &&
          item.destination != PushDestination.latest &&
          item.destination != PushDestination.chat) {
        widget.onOpen(item.destination);
      }
    } on Exception {
      if (_valid) {
        setState(() => _failure = const FormatException('Update failed'));
      }
    } finally {
      _saving.remove(id);
      if (_valid) {
        setState(() {});
        if (_deferred && _saving.isEmpty) {
          _deferred = false;
          _refresh();
        }
      }
    }
  }

  Future<void> _findPage(int offset) async {
    while (_valid && _filtered.length <= offset && _more && !_loading) {
      await _load(append: true);
      if (_failure != null) break;
    }
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _next() async {
    if (_busy) return;
    final offset = _offset + _pageSize;
    await _findPage(offset);
    if (!_valid || _filtered.length <= offset) return;
    setState(() => _visiblePage++);
    _top();
  }

  Future<void> _filter(bool unread) async {
    if (_busy || _unreadOnly == unread) return;
    setState(() {
      _unreadOnly = unread;
      _visiblePage = 0;
    });
    _top();
    await _findPage(0);
  }

  Future<void> _markAll() async {
    if (!_valid || _busy) return;
    setState(() {
      _markingAll = true;
      _failure = null;
    });
    try {
      // The general inbox only has an individual read endpoint. Resolve the
      // pages first so writes cannot shift the pagination during the scan.
      while (_valid && _more) {
        await _load(append: true);
        if (_failure != null) throw const FormatException('Incomplete inbox');
      }
      for (var index = 0; index < _items.length; index++) {
        if (!_valid) return;
        final item = _items[index];
        if (!item.unread) continue;
        final updated = await widget.push.api.markRead(
          widget.revision,
          InboxFeed.latest,
          item,
        );
        if (!_valid) return;
        setState(() => _items[index] = updated);
      }
      if (_valid) {
        _visiblePage = 0;
        _top();
      }
    } on Exception {
      if (mounted && _valid) {
        _visiblePage = 0;
        _failure = null;
        _feedback(context.l10n.notifications_partial);
      }
    } finally {
      if (_valid) {
        setState(() => _markingAll = false);
        unawaited(widget.push.refreshInbox(reload: false));
        if (_deferred) {
          _deferred = false;
          _refresh();
        }
      }
    }
  }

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

  Widget _latestView(BuildContext context) {
    final rows = _filtered;
    final current = rows.skip(_offset).take(_pageSize).toList();
    final canAdvance = _more || rows.length > _offset + current.length;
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
                  child: ListenableBuilder(
                    listenable: widget.push,
                    builder: (context, _) {
                      final count = widget.push.unreadCount;
                      return NotificationHeader(
                        hasItems: _items.isNotEmpty,
                        count:
                            count ??
                            (_more || _page == 0
                                ? null
                                : _items.where((i) => i.unread).length),
                        unreadOnly: _unreadOnly,
                        onFilter: _busy ? null : _filter,
                        enabled: widget.push.enabledFor(widget.userId),
                        onToggle: widget.userId == null || widget.push.busy
                            ? null
                            : _toggle,
                        toggling: widget.push.busy,
                        onMarkAll:
                            !_busy &&
                                (_items.any((i) => i.unread) ||
                                    _more && count != 0)
                            ? _markAll
                            : null,
                      );
                    },
                  ),
                ),
                if (_markingAll || _loading && current.isNotEmpty)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                if (current.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child:
                        _unreadOnly &&
                            _failure == null &&
                            !_loading &&
                            !_markingAll
                        ? BaseEmptyWidget(message: l.notifications_none_unread)
                        : _empty(context),
                  )
                else ...[
                  if (_failure != null)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: _busy ? null : () => _load(),
                        child: Text(l.something_went_wrong_message),
                      ),
                    ),
                  if (_focus != null && !_more && _items.first.id != _focus)
                    SliverToBoxAdapter(child: Text(l.notifications_missing)),
                  SliverList.builder(
                    itemCount: current.length,
                    itemBuilder: (context, index) {
                      final item = current[index];
                      return NotificationRow(
                        item: item,
                        divider: index > 0,
                        focused: _focus != null && _focus == item.id,
                        saving: _saving.contains(item.id),
                        onOpen:
                            _busy ||
                                item.id == null ||
                                (!item.unread &&
                                    item.destination == PushDestination.latest)
                            ? null
                            : () => _act(item),
                        onRead: _busy || item.id == null || !item.unread
                            ? null
                            : () => _act(item, readOnly: true),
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
            page: _visiblePage + 1,
            previous: _busy || _visiblePage == 0
                ? null
                : () {
                    setState(() => _visiblePage--);
                    _top();
                  },
            next: _busy || !canAdvance ? null : _next,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_valid) return const SizedBox.shrink();
    final l = context.l10n;
    if (_latest) return _latestView(context);
    final content = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (_communityFeed && _joined.isNotEmpty)
          SliverToBoxAdapter(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _community,
              items: [
                for (final c in _joined)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      c.label(_arabic!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _loading || _saving.isNotEmpty
                  ? null
                  : (id) {
                      if (id == null || id == _community) return;
                      _community = id;
                      _focus = null;
                      _items.clear();
                      _page = 0;
                      _more = false;
                      unawaited(_load());
                    },
            ),
          ),
        if (_items.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: _empty(context))
        else ...[
          if (_loading)
            const SliverToBoxAdapter(child: LinearProgressIndicator()),
          if (_failure != null)
            SliverToBoxAdapter(
              child: TextButton(
                onPressed: () => _load(),
                child: Text(l.something_went_wrong_message),
              ),
            ),
          if (_focus != null && !_more && _items.first.id != _focus)
            SliverToBoxAdapter(child: Text(l.notifications_missing)),
          SliverList.builder(
            itemCount: _items.length,
            itemBuilder: (context, index) => _row(context, index),
          ),
          if (_more)
            SliverToBoxAdapter(
              child: TextButton(
                onPressed: _loading || _saving.isNotEmpty
                    ? null
                    : () => _load(append: true),
                child: Text(l.home_load_more),
              ),
            ),
        ],
      ],
    );
    return _chat ? content : RefreshIndicator(onRefresh: _pull, child: content);
  }

  Widget _empty(BuildContext context) {
    final l = context.l10n;
    if (_loading) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }
    if (_failure case DioException(
      response: Response(statusCode: 403),
    ) when _chat) {
      return BaseEmptyWidget(message: l.notifications_chat_unavailable);
    }
    if (_failure != null) return BaseErrorWidget(onRetry: () => _load());
    return BaseEmptyWidget(
      message: _communityFeed && _joined.isEmpty
          ? l.notifications_join
          : _focus != null
          ? l.notifications_missing
          : l.notifications_empty,
    );
  }

  Widget _row(BuildContext context, int index) {
    final item = _items[index];
    final locale = MaterialLocalizations.of(context);
    final date = item.createdAt;
    final l = context.l10n;
    final focused = _focus != null && item.id == _focus;
    final saving = _saving.contains(item.id);
    final actionable = !_chat && item.id != null && !saving && !_loading;
    final open =
        item.destination != PushDestination.latest &&
        item.destination != PushDestination.chat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.group != null &&
            (index == 0 || _items[index - 1].group != item.group))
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
                ? () => _act(item)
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
                                ? () => _act(item, like: true)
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
                          ? () => _act(item, readOnly: true)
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
