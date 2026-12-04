import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder for the KPI cards, Next Up and Quick Actions; the hero stays real.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading dashboard',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "Currently waiting" card, then Called and Seated.
        const SkeletonCard(
          radius: AppTheme.cardRadius,
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBlock(width: 130, height: 11),
                    SizedBox(height: 10),
                    SkeletonBlock(width: 110, height: 30),
                  ],
                ),
              ),
              SkeletonBlock(width: 72, height: 48, radius: 16),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(child: _SmallCardSkeleton()),
            SizedBox(width: 10),
            Expanded(child: _SmallCardSkeleton()),
          ],
        ),
        const SizedBox(height: 20),
        const SkeletonBlock(width: 80, height: 16),
        const SizedBox(height: 10),
        const SkeletonBlock(height: 170, radius: AppTheme.cardRadius),
        const SizedBox(height: 20),
        const SkeletonBlock(width: 110, height: 16),
        const SizedBox(height: 10),
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(child: SkeletonBlock(height: 68, radius: AppTheme.cardRadius)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBlock(height: 68, radius: AppTheme.cardRadius)),
            ],
          ),
        ],
      ],
    ),
  );
}

/// Same size as the Called / Seated cards: number, label and a round icon.
class _SmallCardSkeleton extends StatelessWidget {
  const _SmallCardSkeleton();

  @override
  Widget build(BuildContext context) => const SkeletonCard(
    radius: AppTheme.cardRadius,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBlock(width: 34, height: 24),
              SizedBox(height: 6),
              SkeletonBlock(width: 56, height: 11),
            ],
          ),
        ),
        SkeletonBlock.circle(size: 40),
      ],
    ),
  );
}
