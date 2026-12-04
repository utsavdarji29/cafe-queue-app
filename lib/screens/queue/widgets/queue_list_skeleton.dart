import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder queue cards for today's queue and the history list.
class QueueListSkeleton extends StatelessWidget {
  const QueueListSkeleton({required this.label, this.cardCount = 5, super.key});

  final String label;
  final int cardCount;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: label,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      children: [for (var index = 0; index < cardCount; index++) const _QueueCardSkeleton()],
    ),
  );
}

/// Same shape as a queue card: token chip, name and details, status badge, then an action row.
class _QueueCardSkeleton extends StatelessWidget {
  const _QueueCardSkeleton();

  @override
  Widget build(BuildContext context) => const SkeletonCard(
    radius: AppTheme.cardRadius,
    margin: EdgeInsets.only(bottom: 12),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: 48, height: 36, radius: 12),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBlock(width: 120, height: 14),
                  SizedBox(height: 8),
                  SkeletonBlock(width: 150, height: 10),
                ],
              ),
            ),
            SkeletonBlock(width: 72, height: 22, radius: 20),
          ],
        ),
        SizedBox(height: 26),
        Row(
          children: [
            SkeletonBlock(width: 140, height: 38, radius: 14),
            Spacer(),
            SkeletonBlock(width: 96, height: 14),
          ],
        ),
      ],
    ),
  );
}
