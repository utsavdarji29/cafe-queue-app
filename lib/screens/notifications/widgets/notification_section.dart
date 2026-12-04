import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';

/// A date heading ("TODAY") followed by its notification cards.
class NotificationSection extends StatelessWidget {
  const NotificationSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            title.toUpperCase(),
            style: AppTheme.sans(
              11.5,
              weight: FontWeight.w700,
              color: AppTheme.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          child,
        ],
      ],
    ),
  );
}
