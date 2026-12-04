import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../models/owner_notification.dart';

/// Icon, label and colours used to draw one notification category (design tile colours).
class NotificationCategoryStyle {
  const NotificationCategoryStyle({
    required this.icon,
    required this.label,
    required this.color,
    required this.tint,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color tint;

  /// Returns the visual style for the given category.
  static NotificationCategoryStyle forCategory(
    OwnerNotificationCategory category,
  ) => switch (category) {
    OwnerNotificationCategory.access => const NotificationCategoryStyle(
      icon: LucideIcons.shieldAlert,
      label: 'Account access',
      color: AppTheme.red,
      tint: AppTheme.redBg,
    ),
    OwnerNotificationCategory.queue => const NotificationCategoryStyle(
      icon: LucideIcons.users,
      label: 'Queue',
      color: AppTheme.green,
      tint: AppTheme.greenBg,
    ),
    OwnerNotificationCategory.security => const NotificationCategoryStyle(
      icon: LucideIcons.keyRound,
      label: 'Security',
      color: AppTheme.blue,
      tint: AppTheme.blueBg,
    ),
    OwnerNotificationCategory.plan => const NotificationCategoryStyle(
      icon: LucideIcons.crown,
      label: 'Plan',
      color: AppTheme.brown,
      tint: AppTheme.accentSoft,
    ),
    OwnerNotificationCategory.account => const NotificationCategoryStyle(
      icon: LucideIcons.store,
      label: 'Cafe account',
      color: AppTheme.brown,
      tint: AppTheme.sand,
    ),
  };
}

/// Rounded, tinted icon tile that marks a notification category.
class NotificationCategoryIcon extends StatelessWidget {
  const NotificationCategoryIcon({
    required this.style,
    this.size = 40,
    super.key,
  });

  final NotificationCategoryStyle style;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: style.tint,
      borderRadius: BorderRadius.circular(size * 0.325),
    ),
    child: Icon(style.icon, size: size * 0.45, color: style.color),
  );
}
