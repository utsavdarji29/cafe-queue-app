import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../config/app_theme.dart';
import '../../../models/owner_notification.dart';
import 'notification_category_style.dart';
import 'notification_time_label.dart';

/// Opens the full notification in a bottom sheet.
Future<void> showNotificationDetailSheet(
  BuildContext context,
  OwnerNotification item,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: AppTheme.brownDark.withValues(alpha: 0.45),
  builder: (_) => NotificationDetailSheet(item: item),
);

/// Full view of one notification with a related shortcut when one exists.
class NotificationDetailSheet extends StatelessWidget {
  const NotificationDetailSheet({required this.item, super.key});

  final OwnerNotification item;

  /// Returns the related screen shortcut for this category, if any.
  ({String label, String route, IconData icon})? _findShortcut() =>
      switch (item.category) {
        OwnerNotificationCategory.plan => (
          label: 'View plan',
          route: '/settings',
          icon: Icons.workspace_premium_outlined,
        ),
        OwnerNotificationCategory.account => (
          label: 'Open profile',
          route: '/profile',
          icon: Icons.storefront_outlined,
        ),
        OwnerNotificationCategory.security => (
          label: 'Change password',
          route: '/change-password',
          icon: Icons.key_outlined,
        ),
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final style = NotificationCategoryStyle.forCategory(item.category);
    final shortcut = _findShortcut();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3D6CA),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  NotificationCategoryIcon(style: style, size: 54),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: style.tint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      style.label.toUpperCase(),
                      style: AppTheme.sans(
                        10.5,
                        weight: FontWeight.w700,
                        color: style.color,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(item.title, style: AppTheme.serif(23, height: 1.25)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppTheme.brown.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    formatFullTime(item.createdAt),
                    style: AppTheme.sans(
                      12.5,
                      color: AppTheme.brown.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF0E6DC)),
                ),
                child: Text(
                  item.message,
                  style: AppTheme.sans(15).copyWith(height: 1.55),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 14,
                    color: AppTheme.brown.withValues(alpha: 0.55),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Sent by Cafe Queue admin',
                    style: AppTheme.sans(
                      12,
                      color: AppTheme.brown.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (shortcut != null) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.pop(context);
                    router.push<void>(shortcut.route);
                  },
                  icon: Icon(shortcut.icon, size: 19),
                  label: Text(shortcut.label),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
