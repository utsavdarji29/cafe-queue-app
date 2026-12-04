import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../models/owner_notification.dart';
import '../../widgets/qe_ui.dart';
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
  barrierColor: Colors.black.withValues(alpha: 0.55),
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
          icon: LucideIcons.crown,
        ),
        OwnerNotificationCategory.account => (
          label: 'Open profile',
          route: '/profile',
          icon: LucideIcons.store,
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  NotificationCategoryIcon(style: style, size: 44),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: style.tint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      style.label.toUpperCase(),
                      style: AppTheme.sans(
                        10.5,
                        weight: FontWeight.w700,
                        color: style.color,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(item.title, style: AppTheme.serif(20, color: AppTheme.ink, height: 1.25)),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(LucideIcons.clock, size: 13, color: AppTheme.muted),
                  const SizedBox(width: 5),
                  Text(
                    formatFullTime(item.createdAt),
                    style: AppTheme.mono(12, weight: FontWeight.w600, color: AppTheme.muted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  item.message,
                  style: AppTheme.sans(13.5, color: AppTheme.body).copyWith(height: 1.6),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(LucideIcons.shieldCheck, size: 13, color: AppTheme.muted),
                  const SizedBox(width: 5),
                  Text(
                    'Sent by QueueEasy admin',
                    style: AppTheme.sans(12, weight: FontWeight.w500, color: AppTheme.muted),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (shortcut != null) ...[
                QeButton(
                  label: shortcut.label,
                  icon: shortcut.icon,
                  size: QeSize.md,
                  fullWidth: true,
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.pop(context);
                    router.push<void>(shortcut.route);
                  },
                ),
                const SizedBox(height: 10),
              ],
              QeButton(
                label: 'Done',
                variant: QeVariant.secondary,
                size: QeSize.md,
                fullWidth: true,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
