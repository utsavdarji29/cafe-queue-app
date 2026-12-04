import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_theme.dart';
import '../../models/owner_notification.dart';
import '../../providers/owner_notifications_provider.dart';
import '../../providers/providers.dart';
import '../widgets/qe_ui.dart';
import '../widgets/shared.dart';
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
      AppSnackBar.error(context, 'Could not mark this update as read.');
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
      AppSnackBar.success(context, 'All notifications marked as read');
    } catch (_) {
      if (!mounted) return;
      setState(() => _readAllUpToId = previous);
      AppSnackBar.error(context, 'Could not mark all updates as read.');
    }
  }

  /// Opens the detail sheet and marks the item read.
  void _openNotification(OwnerNotification item) {
    _markRead(item);
    showNotificationDetailSheet(context, item);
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
      appBar: QePageHeader(
        title: 'Notifications',
        subtitle: 'Stay updated with your cafe activity.',
        actions: [
          if (unreadCount > 0) _ReadAllChip(onTap: () => _markAllRead(inbox.items)),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.brown,
        onRefresh: _refresh,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _InboxFilter(
                showUnreadOnly: _showUnreadOnly,
                totalCount: inbox.items.length,
                unreadCount: unreadCount,
                onChanged: (value) => setState(() => _showUnreadOnly = value),
              ),
            ),
            const SizedBox(height: 16),
            ..._buildInboxBody(inbox, visible),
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
        QeEmptyCard(
          icon: LucideIcons.wifiOff,
          title: 'Could not load notifications',
          message: 'Check your connection and try again.',
          actions: [
            QeButton(
              label: 'Try again',
              variant: QeVariant.secondary,
              size: QeSize.sm,
              icon: LucideIcons.rotateCw,
              onPressed: () => ref.invalidate(ownerNotificationsProvider(null)),
            ),
          ],
        ),
      ];
    }
    if (visible.isEmpty) {
      return [
        _showUnreadOnly
            ? const QeEmptyCard(
                icon: LucideIcons.bell,
                title: 'All caught up',
                message: 'There are no unread updates right now.',
              )
            : const QeEmptyCard(
                icon: LucideIcons.bell,
                title: 'No notifications yet',
                message: 'Updates from the admin about your cafe will appear here.',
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
          child: QeButton(
            label: 'Could not load older updates. Retry',
            variant: QeVariant.tertiary,
            size: QeSize.sm,
            icon: LucideIcons.rotateCw,
            onPressed: () =>
                ref.invalidate(ownerNotificationsProvider(_cursors.last)),
          ),
        ),
      if (inbox.nextCursor == null &&
          !inbox.olderPageLoading &&
          inbox.items.length > 5)
        Center(
          child: Text(
            'You\'ve seen all your updates',
            style: AppTheme.sans(12, weight: FontWeight.w500, color: AppTheme.muted),
          ),
        ),
    ];
  }
}

/// "Read All" header chip, shown while there are unread updates.
class _ReadAllChip extends StatelessWidget {
  const _ReadAllChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Mark all as read',
    excludeSemantics: true,
    child: QePressable(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppTheme.accentSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.checkCheck, size: 14, color: AppTheme.brown),
            const SizedBox(width: 4),
            Text('Read All', style: AppTheme.sans(11.5, weight: FontWeight.w700, color: AppTheme.brown)),
          ],
        ),
      ),
    ),
  );
}

/// Segmented control: "All (n)" / "Unread (n)".
class _InboxFilter extends StatelessWidget {
  const _InboxFilter({
    required this.showUnreadOnly,
    required this.totalCount,
    required this.unreadCount,
    required this.onChanged,
  });

  final bool showUnreadOnly;
  final int totalCount;
  final int unreadCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0x99E6D9CA),
      borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSegment('All ($totalCount)', selected: !showUnreadOnly, value: false),
        const SizedBox(width: 4),
        _buildSegment('Unread ($unreadCount)', selected: showUnreadOnly, value: true),
      ],
    ),
  );

  /// Builds one segment; the selected one is filled copper.
  Widget _buildSegment(String label, {required bool selected, required bool value}) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        height: 34,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppTheme.brown : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
          boxShadow: selected
              ? const [BoxShadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x0D000000))]
              : null,
        ),
        child: Text(
          label,
          style: AppTheme.sans(
            12.5,
            weight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.body,
          ),
        ),
      ),
    ),
  );
}
