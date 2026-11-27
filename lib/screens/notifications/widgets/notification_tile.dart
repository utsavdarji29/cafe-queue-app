import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../models/owner_notification.dart';
import 'notification_category_style.dart';
import 'notification_time_label.dart';

/// One notification card: category icon, title, two-line preview, time and unread dot.
/// Unread rows can be swiped left to mark them read.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    required this.item,
    required this.isRead,
    required this.now,
    required this.onOpen,
    required this.onMarkRead,
    super.key,
  });

  final OwnerNotification item;
  final bool isRead;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    final style = NotificationCategoryStyle.forCategory(item.category);
    final card = Material(
      color: isRead ? Colors.white : const Color(0xFFFFFAF3),
      child: InkWell(
        onTap: onOpen,
        splashColor: AppTheme.creamShade,
        highlightColor: AppTheme.creamShade.withValues(alpha: 0.5),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 3,
                color: isRead ? Colors.transparent : AppTheme.amber,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 14, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NotificationCategoryIcon(style: style),
                      const SizedBox(width: 12),
                      Expanded(child: _buildText()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final content = isRead
        ? card
        : Dismissible(
            key: ValueKey('notification-${item.id}'),
            direction: DismissDirection.endToStart,
            background: _buildSwipeBackground(),
            confirmDismiss: (_) async {
              onMarkRead();
              return false;
            },
            child: card,
          );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isRead
              ? const Color(0xFFF0E6DC)
              : AppTheme.amber.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: isRead ? 0.04 : 0.07),
            blurRadius: 16,
            spreadRadius: -4,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(17), child: content),
    );
  }

  /// Builds the title, time, unread dot and message preview.
  Widget _buildText() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.sans(
                15,
                weight: isRead ? FontWeight.w600 : FontWeight.w700,
                color: isRead
                    ? AppTheme.brownDark.withValues(alpha: 0.82)
                    : AppTheme.brownDark,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRelativeTime(item.createdAt, now),
            style: AppTheme.sans(
              11.5,
              weight: isRead ? FontWeight.w500 : FontWeight.w700,
              color: isRead
                  ? AppTheme.brown.withValues(alpha: 0.55)
                  : AppTheme.brown,
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              item.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.sans(
                13.5,
                color: AppTheme.brownDark.withValues(
                  alpha: isRead ? 0.55 : 0.72,
                ),
              ).copyWith(height: 1.38),
            ),
          ),
          if (!isRead)
            Padding(
              padding: const EdgeInsets.only(left: 10, top: 5),
              child: Container(
                key: ValueKey('unread-dot-${item.id}'),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppTheme.amber,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.amber.withValues(alpha: 0.45),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );

  /// Builds the brown panel shown while swiping a row to mark it read.
  Widget _buildSwipeBackground() => Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: 22),
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF8A6448), AppTheme.brown]),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.done_all_rounded, color: Colors.white, size: 20),
        const SizedBox(width: 6),
        Text(
          'Mark read',
          style: AppTheme.sans(
            13,
            color: Colors.white,
            weight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
