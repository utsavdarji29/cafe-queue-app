import 'package:flutter/material.dart';

import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder settings: queue and notification cards with switch rows, then the save button.
class SettingsSkeleton extends StatelessWidget {
  const SettingsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading settings',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBlock(width: 80, height: 13),
        const SizedBox(height: 10),
        SkeletonCard(
          child: Column(
            children: [
              _buildSwitchRow(),
              const SizedBox(height: 22),
              _buildSwitchRow(trailingWidth: 54),
              const SizedBox(height: 16),
              const SkeletonBlock(height: 6, radius: 3),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SkeletonBlock(width: 110, height: 13),
        const SizedBox(height: 10),
        SkeletonCard(
          child: Column(
            children: [
              _buildSwitchRow(),
              const SizedBox(height: 22),
              const Row(
                children: [
                  Expanded(child: SkeletonBlock(height: 40, radius: 20)),
                  SizedBox(width: 8),
                  Expanded(child: SkeletonBlock(height: 40, radius: 20)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SkeletonBlock(height: 52, radius: 12),
      ],
    ),
  );

  /// Title, subtitle and a switch-sized block on the right.
  Widget _buildSwitchRow({double trailingWidth = 44}) => Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: 140, height: 14),
            SizedBox(height: 8),
            SkeletonBlock(width: 210, height: 10),
          ],
        ),
      ),
      SkeletonBlock(width: trailingWidth, height: 26, radius: 13),
    ],
  );
}
