import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../models/owner_notification.dart';
import '../../widgets/qe_ui.dart';
import 'notification_category_style.dart';
import 'notification_time_label.dart';

/// One notification card: category tile, title with unread dot, message and time.
/// Unread cards are tinted, show an inline "Read" button and can be swiped either way to mark
/// them read (the card springs back and stays in the list).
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
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isRead ? Colors.white : const Color(0x73FBEAD6),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: isRead ? const Color(0xCCE6D9CA) : const Color(0xA6E2954B)),
        boxShadow: isRead
            ? null
            : const [BoxShadow(offset: Offset(0, 4), blurRadius: 14, spreadRadius: -6, color: Color(0x1F0F172A))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NotificationCategoryIcon(style: style),
          const SizedBox(width: 12),
          Expanded(child: _buildText()),
          if (!isRead) ...[
            const SizedBox(width: 10),
            Semantics(
              button: true,
              label: 'Mark as read',
              excludeSemantics: true,
              child: QePressable(
                scale: 0.9,
                onTap: onMarkRead,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text('Read', style: AppTheme.sans(11, weight: FontWeight.w700, color: AppTheme.brown)),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final tappable = QePressable(scale: 0.985, onTap: onOpen, child: card);
    if (isRead) return tappable;

    return Dismissible(
      key: ValueKey('notification-${item.id}'),
      background: _buildSwipeBackground(Alignment.centerLeft),
      secondaryBackground: _buildSwipeBackground(Alignment.centerRight),
      confirmDismiss: (_) async {
        onMarkRead();
        return false;
      },
      child: tappable,
    );
  }

  /// Builds the title (with unread dot), message and time.
  Widget _buildText() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Flexible(
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.sans(14, weight: FontWeight.w700, color: AppTheme.ink),
            ),
          ),
          if (!isRead) ...[
            const SizedBox(width: 6),
            Container(
              key: ValueKey('unread-dot-${item.id}'),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: AppTheme.brown, shape: BoxShape.circle),
            ),
          ],
        ],
      ),
      const SizedBox(height: 2),
      Text(
        item.message,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.sans(12.5, color: AppTheme.body).copyWith(height: 1.375),
      ),
      const SizedBox(height: 4),
      Text(
        formatListTime(item.createdAt, now),
        style: AppTheme.mono(10.5, weight: FontWeight.w600, color: AppTheme.muted),
      ),
    ],
  );

  /// Soft caramel panel with "Mark read", shown while a card is swiped.
  Widget _buildSwipeBackground(Alignment alignment) => Container(
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 22),
    decoration: BoxDecoration(
      color: AppTheme.accentSoft,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.checkCheck, color: AppTheme.brown, size: 18),
        const SizedBox(width: 6),
        Text('Mark read', style: AppTheme.sans(12.5, color: AppTheme.brown, weight: FontWeight.w700)),
      ],
    ),
  );
}
