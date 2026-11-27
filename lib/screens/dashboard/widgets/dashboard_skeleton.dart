import 'package:flutter/material.dart';

import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder for the dashboard stat cards and quick actions; the hero stays real.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading dashboard',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBlock(width: 130, height: 15),
        const SizedBox(height: 12),
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(child: _StatCardSkeleton()),
              SizedBox(width: 10),
              Expanded(child: _StatCardSkeleton()),
            ],
          ),
        ],
        const SizedBox(height: 22),
        const SkeletonBlock(width: 110, height: 15),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(child: SkeletonBlock(height: 52, radius: 12)),
            SizedBox(width: 12),
            Expanded(child: SkeletonBlock(height: 52, radius: 12)),
          ],
        ),
      ],
    ),
  );
}

/// Same size as a real stat card: icon tile, number and label.
class _StatCardSkeleton extends StatelessWidget {
  const _StatCardSkeleton();

  @override
  Widget build(BuildContext context) => const SkeletonCard(
    radius: 16,
    padding: EdgeInsets.all(14),
    child: Row(
      children: [
        SkeletonBlock(width: 44, height: 44, radius: 12),
        SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: 34, height: 22),
            SizedBox(height: 6),
            SkeletonBlock(width: 56, height: 10),
          ],
        ),
      ],
    ),
  );
}
