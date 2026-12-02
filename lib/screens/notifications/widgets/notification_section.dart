import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';

/// A date heading ("TODAY") followed by its notification cards.
class NotificationSection extends StatelessWidget {
  const NotificationSection({
    required this.title,
    required this.children,
    this.unreadCount = 0,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final int unreadCount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
          child: Row(
            children: [
              Text(
                title.toUpperCase(),
                style: AppTheme.sans(
                  11.5,
                  weight: FontWeight.w700,
                  color: AppTheme.brown.withValues(alpha: 0.75),
                  letterSpacing: 1.3,
                ),
              ),
              if (unreadCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$unreadCount new',
                    style: AppTheme.sans(
                      10.5,
                      weight: FontWeight.w700,
                      color: const Color(0xFF8A5016),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              const Expanded(child: Divider(color: Color(0xFFEAD9C4))),
            ],
          ),
        ),
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: 10),
          child,
        ],
      ],
    ),
  );
}
