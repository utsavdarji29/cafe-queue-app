import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../models/owner_notification.dart';

/// Icon, label and colors used to draw one notification category.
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
      icon: Icons.shield_outlined,
      label: 'Account access',
      color: Color(0xFFB23A2E),
      tint: Color(0xFFFBEAE7),
    ),
    OwnerNotificationCategory.queue => const NotificationCategoryStyle(
      icon: Icons.groups_2_outlined,
      label: 'Queue',
      color: Color(0xFF2E7D4F),
      tint: Color(0xFFE6F3EB),
    ),
    OwnerNotificationCategory.security => const NotificationCategoryStyle(
      icon: Icons.key_outlined,
      label: 'Security',
      color: Color(0xFF3A5A8C),
      tint: Color(0xFFE8EEF8),
    ),
    OwnerNotificationCategory.plan => const NotificationCategoryStyle(
      icon: Icons.workspace_premium_outlined,
      label: 'Plan',
      color: Color(0xFFB7791F),
      tint: Color(0xFFFCF1DE),
    ),
    OwnerNotificationCategory.account => const NotificationCategoryStyle(
      icon: Icons.storefront_outlined,
      label: 'Cafe account',
      color: AppTheme.brown,
      tint: AppTheme.creamShade,
    ),
  };
}

/// Rounded, tinted icon tile that marks a notification category.
class NotificationCategoryIcon extends StatelessWidget {
  const NotificationCategoryIcon({
    required this.style,
    this.size = 44,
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
      borderRadius: BorderRadius.circular(size * 0.32),
      border: Border.all(color: style.color.withValues(alpha: 0.12)),
    ),
    child: Icon(style.icon, size: size * 0.5, color: style.color),
  );
}
