import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../models/owner_notification.dart';
import '../../providers/owner_notifications_provider.dart';
import '../../providers/providers.dart';
import 'widgets/notification_detail_sheet.dart';
import 'widgets/notification_section.dart';
import 'widgets/notification_skeleton.dart';
import 'widgets/notification_tile.dart';
import 'widgets/notification_time_label.dart';

/// Owner inbox: admin updates grouped by date, with an unread filter,
/// optimistic read marking, swipe-to-read and endless scrolling.
class OwnerNotificationsScreen extends ConsumerStatefulWidget {
  const OwnerNotificationsScreen({super.key});

  @override
  ConsumerState<OwnerNotificationsScreen> createState() =>
      _OwnerNotificationsScreenState();
}

/// Result of combining every loaded page.
typedef _LoadedInbox = ({
  List<OwnerNotification> items,
  bool firstPageLoading,
  bool firstPageFailed,
  bool olderPageLoading,
  bool olderPageFailed,
  int? nextCursor,
});

class _OwnerNotificationsScreenState
    extends ConsumerState<OwnerNotificationsScreen> {
  final _cursors = <int?>[null];
  final _readIds = <int>{};
  final _scroll = ScrollController();
  int? _readAllUpToId;
  bool _showUnreadOnly = false;
  int? _pendingNextCursor;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadOlderNearBottom);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// True when the item is read on the server or marked read in this session.
  bool _isRead(OwnerNotification item) =>
      item.read ||
      _readIds.contains(item.id) ||
      (_readAllUpToId != null && item.id <= _readAllUpToId!);

  /// Reloads the first page and forgets local read marks.
  Future<void> _refresh() async {
    setState(() {
      _cursors.removeRange(1, _cursors.length);
      _readIds.clear();
      _readAllUpToId = null;
    });
    ref.invalidate(ownerUnreadCountProvider);
    ref.invalidate(ownerNotificationsProvider(null));
    try {
      await ref.read(ownerNotificationsProvider(null).future);
    } catch (_) {
      // The page renders the retry state.
    }
  }

  /// Queues the next page when the list is scrolled close to the end.
  void _loadOlderNearBottom() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 320) _loadOlderPage();
  }

  /// Adds the next cursor once, so the next page starts loading.
  void _loadOlderPage() {
    final cursor = _pendingNextCursor;
    if (cursor == null || _cursors.contains(cursor)) return;
    setState(() => _cursors.add(cursor));
  }

  /// Marks one item read straight away and rolls back if the server fails.
  Future<void> _markRead(OwnerNotification item) async {
    if (_isRead(item)) return;
    setState(() => _readIds.add(item.id));
    try {
      await ref.read(apiServiceProvider).markOwnerNotificationRead(item.id);
      if (mounted) ref.invalidate(ownerUnreadCountProvider);
    } catch (_) {
      if (!mounted) return;
      setState(() => _readIds.remove(item.id));
      _showMessage('Could not mark this update as read.');
    }
  }

  /// Marks every loaded item read straight away and rolls back on failure.
  Future<void> _markAllRead(List<OwnerNotification> items) async {
    if (items.isEmpty) return;
    final previous = _readAllUpToId;
    setState(
      () => _readAllUpToId = items.map((item) => item.id).reduce(math.max),
    );
    try {
      await ref.read(apiServiceProvider).markAllOwnerNotificationsRead();
      if (!mounted) return;
      ref.invalidate(ownerUnreadCountProvider);
      _showMessage('All caught up. Every update is marked as read.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _readAllUpToId = previous);
      _showMessage('Could not mark all updates as read.');
    }
  }

  /// Opens the detail sheet and marks the item read.
  void _openNotification(OwnerNotification item) {
    _markRead(item);
    showNotificationDetailSheet(context, item);
  }

  /// Shows a short floating message.
  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(backgroundColor: AppTheme.brownDark, content: Text(text)),
      );
  }

  /// Combines every requested page into one list plus its loading state.
  _LoadedInbox _combineLoadedPages() {
    final items = <OwnerNotification>[];
    var firstPageLoading = false;
    var firstPageFailed = false;
    var olderPageLoading = false;
    var olderPageFailed = false;
    int? nextCursor;
    for (final (index, cursor) in _cursors.indexed) {
      final page = ref.watch(ownerNotificationsProvider(cursor));
      if (page.isLoading && !page.hasValue) {
        index == 0 ? firstPageLoading = true : olderPageLoading = true;
        break;
      }
      if (page.hasError && !page.hasValue) {
        index == 0 ? firstPageFailed = true : olderPageFailed = true;
        break;
      }
      final value = page.requireValue;
      items.addAll(value.items);
      nextCursor = value.nextCursor;
    }
    return (
      items: items,
      firstPageLoading: firstPageLoading,
      firstPageFailed: firstPageFailed,
      olderPageLoading: olderPageLoading,
      olderPageFailed: olderPageFailed,
      nextCursor: olderPageLoading || olderPageFailed ? null : nextCursor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final inbox = _combineLoadedPages();
    _pendingNextCursor = inbox.nextCursor;
    final serverUnread = ref.watch(ownerUnreadCountProvider).valueOrNull ?? 0;
    final loadedUnread = inbox.items.where((item) => !_isRead(item)).length;
    final unreadCount = _readAllUpToId != null
        ? loadedUnread
        : math.max(serverUnread - _readIds.length, loadedUnread);
    final visible = _showUnreadOnly
        ? inbox.items.where((item) => !_isRead(item)).toList()
        : inbox.items;

    // Short lists cannot be scrolled, so fetch the next page directly.
    if (inbox.nextCursor != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _scroll.hasClients &&
            _scroll.position.maxScrollExtent <= 0) {
          _loadOlderPage();
        }
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: RefreshIndicator(
        color: AppTheme.brown,
        edgeOffset: 120,
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _InboxHeader(
              unreadCount: unreadCount,
              onMarkAllRead: unreadCount > 0
                  ? () => _markAllRead(inbox.items)
                  : null,
            ),
            SliverToBoxAdapter(
              child: _InboxFilter(
                showUnreadOnly: _showUnreadOnly,
                unreadCount: unreadCount,
                onChanged: (value) => setState(() => _showUnreadOnly = value),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              sliver: SliverList.list(
                children: _buildInboxBody(inbox, visible),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the date sections, or the loading, error or empty state.
  List<Widget> _buildInboxBody(
    _LoadedInbox inbox,
    List<OwnerNotification> visible,
  ) {
    if (inbox.firstPageLoading) return const [NotificationSkeleton()];
    if (inbox.firstPageFailed) {
      return [
        _InboxEmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load notifications',
          message: 'Check your connection and try again.',
          action: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(160, 46)),
            onPressed: () => ref.invalidate(ownerNotificationsProvider(null)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      return [
        _showUnreadOnly
            ? const _InboxEmptyState(
                icon: Icons.done_all_rounded,
                title: 'You\'re all caught up',
                message: 'There are no unread updates right now.',
              )
            : const _InboxEmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications yet',
                message:
                    'Updates from the admin about your cafe will appear here.',
              ),
      ];
    }

    final now = DateTime.now();
    final sections = <NotificationDateSection, List<OwnerNotification>>{};
    for (final item in visible) {
      sections
          .putIfAbsent(findDateSection(item.createdAt, now), () => [])
          .add(item);
    }
    return [
      for (final MapEntry(key: section, value: items) in sections.entries)
        NotificationSection(
          title: buildSectionTitle(section),
          unreadCount: items.where((item) => !_isRead(item)).length,
          children: [
            for (final item in items)
              NotificationTile(
                key: ValueKey(item.id),
                item: item,
                isRead: _isRead(item),
                now: now,
                onOpen: () => _openNotification(item),
                onMarkRead: () => _markRead(item),
              ),
          ],
        ),
      if (inbox.olderPageLoading) const NotificationSkeleton(rowCount: 2),
      if (inbox.olderPageFailed)
        Center(
          child: TextButton.icon(
            onPressed: () =>
                ref.invalidate(ownerNotificationsProvider(_cursors.last)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Could not load older updates. Retry'),
          ),
        ),
      if (inbox.nextCursor == null &&
          !inbox.olderPageLoading &&
          inbox.items.length > 5)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Center(
            child: Text(
              'You\'ve seen all your updates',
              style: AppTheme.sans(
                12,
                color: AppTheme.brown.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
    ];
  }
}

/// Brown gradient header that shrinks into a normal app bar on scroll.
class _InboxHeader extends StatelessWidget {
  const _InboxHeader({required this.unreadCount, required this.onMarkAllRead});

  final int unreadCount;
  final VoidCallback? onMarkAllRead;

  static const double _expandedHeight = 176;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return SliverAppBar(
      pinned: true,
      expandedHeight: _expandedHeight,
      backgroundColor: AppTheme.brown,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      actions: [
        if (onMarkAllRead != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: onMarkAllRead,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.amber,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Mark all read'),
            ),
          ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, box) {
          final collapsed = kToolbarHeight + topInset;
          final expanded = _expandedHeight + topInset;
          final progress =
              ((box.maxHeight - collapsed) / (expanded - collapsed)).clamp(
                0.0,
                1.0,
              );
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(26),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF3A2418),
                    Color(0xFF985A1C),
                    Color(0xFF3A2418),
                  ],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -30,
                    bottom: -40,
                    child: Opacity(
                      opacity: 0.07 * progress,
                      child: const Icon(
                        Icons.notifications_rounded,
                        size: 170,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20 + 36 * (1 - progress),
                    right: 20,
                    bottom: 14 + 8 * progress,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (progress > 0.05)
                          Opacity(
                            opacity: progress,
                            child: Text(
                              unreadCount > 0
                                  ? '$unreadCount UNREAD ${unreadCount == 1 ? 'UPDATE' : 'UPDATES'}'
                                  : 'ALL CAUGHT UP',
                              style: AppTheme.sans(
                                11.5,
                                weight: FontWeight.w700,
                                color: AppTheme.amber,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ),
                        SizedBox(height: 4 * progress),
                        Text(
                          'Notifications',
                          style: AppTheme.serif(
                            19 + 9 * progress,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Two-option pill switch: All or Unread (with count).
class _InboxFilter extends StatelessWidget {
  const _InboxFilter({
    required this.showUnreadOnly,
    required this.unreadCount,
    required this.onChanged,
  });

  final bool showUnreadOnly;
  final int unreadCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFEAD9C4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPill('All', selected: !showUnreadOnly, value: false),
              _buildPill(
                'Unread',
                selected: showUnreadOnly,
                value: true,
                count: unreadCount,
              ),
            ],
          ),
        ),
        const Spacer(),
        if (unreadCount > 0)
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.swipe_left_rounded,
                  size: 15,
                  color: AppTheme.brown.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Swipe to read',
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.sans(
                      11.5,
                      color: AppTheme.brown.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  /// Builds one pill; the selected pill is filled brown.
  Widget _buildPill(
    String label, {
    required bool selected,
    required bool value,
    int count = 0,
  }) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.brown : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTheme.sans(
                13,
                weight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.brown,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.amber
                      : AppTheme.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: AppTheme.sans(
                    11,
                    weight: FontWeight.w700,
                    color: selected
                        ? AppTheme.brownDark
                        : const Color(0xFF8A5016),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Centered illustration, title and message for empty and error states.
class _InboxEmptyState extends StatelessWidget {
  const _InboxEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
    child: Column(
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Colors.white, AppTheme.creamShade],
            ),
            border: Border.all(color: const Color(0xFFEAD9C4)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brown.withValues(alpha: 0.10),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Icon(icon, size: 48, color: AppTheme.brown),
        ),
        const SizedBox(height: 22),
        Text(title, textAlign: TextAlign.center, style: AppTheme.serif(21)),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTheme.sans(
            14,
            color: AppTheme.brownDark.withValues(alpha: 0.62),
          ).copyWith(height: 1.45),
        ),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}
