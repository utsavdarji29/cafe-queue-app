import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder settings: the queue card (status row and wait-time slider) and the customer
/// messages card (switch row and channel tiles).
class SettingsSkeleton extends StatelessWidget {
  const SettingsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading settings',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      children: [
        SkeletonCard(
          radius: AppTheme.cardRadius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBlock(width: 130, height: 16),
              const SizedBox(height: 16),
              _buildSwitchRow(),
              const SizedBox(height: 22),
              _buildSwitchRow(trailingWidth: 56, trailingHeight: 22),
              const SizedBox(height: 18),
              const SkeletonBlock(height: 6, radius: 3),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SkeletonCard(
          radius: AppTheme.cardRadius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBlock(width: 160, height: 16),
              const SizedBox(height: 16),
              _buildSwitchRow(),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Expanded(child: SkeletonBlock(height: 64, radius: AppTheme.buttonRadius)),
                  SizedBox(width: 10),
                  Expanded(child: SkeletonBlock(height: 64, radius: AppTheme.buttonRadius)),
                  SizedBox(width: 10),
                  Expanded(child: SkeletonBlock(height: 64, radius: AppTheme.buttonRadius)),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  /// Title, subtitle and a switch-sized block on the right.
  Widget _buildSwitchRow({double trailingWidth = 52, double trailingHeight = 30}) => Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: 140, height: 14),
            SizedBox(height: 8),
            SkeletonBlock(width: 200, height: 10),
          ],
        ),
      ),
      SkeletonBlock(width: trailingWidth, height: trailingHeight, radius: 999),
    ],
  );
}
