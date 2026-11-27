import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder for one queue entry: brown header card, details card and action buttons.
class QueueDetailSkeleton extends StatelessWidget {
  const QueueDetailSkeleton({super.key});

  static const Color _onBrown = Color(0x26FFFFFF);

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading customer',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.brown,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            children: [
              SkeletonBlock(width: 68, height: 68, radius: 16, color: _onBrown),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBlock(width: 140, height: 20, color: _onBrown),
                    SizedBox(height: 8),
                    SkeletonBlock(width: 100, height: 12, color: _onBrown),
                    SizedBox(height: 12),
                    SkeletonBlock(width: 70, height: 22, radius: 20, color: _onBrown),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SkeletonCard(
          child: Column(
            children: [
              for (var row = 0; row < 4; row++) ...[
                if (row > 0) const SizedBox(height: 16),
                const Row(
                  children: [
                    SkeletonBlock(width: 36, height: 36, radius: 10),
                    SizedBox(width: 12),
                    SkeletonBlock(width: 90, height: 11),
                    Spacer(),
                    SkeletonBlock(width: 70, height: 13),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SkeletonBlock(height: 52, radius: 12),
        const SizedBox(height: 10),
        const SkeletonBlock(height: 52, radius: 12),
      ],
    ),
  );
}
