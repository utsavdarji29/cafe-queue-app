import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder profile: the centred dark hero (avatar tile, name, badges), then the cafe
/// information and account cards overlapping it.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  static const Color _onDark = Color(0x1FFFFFFF);

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading profile',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: AppTheme.ink,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppTheme.heroRadius)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              child: Column(
                children: [
                  Text('Your Profile', style: AppTheme.serif(20, color: Colors.white)),
                  const SizedBox(height: 16),
                  const SkeletonBlock(width: 64, height: 64, radius: 20, color: _onDark),
                  const SizedBox(height: 14),
                  const SkeletonBlock(width: 160, height: 20, color: _onDark),
                  const SizedBox(height: 8),
                  const SkeletonBlock(width: 110, height: 12, color: _onDark),
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SkeletonBlock(width: 100, height: 24, radius: 999, color: _onDark),
                      SizedBox(width: 8),
                      SkeletonBlock(width: 84, height: 24, radius: 999, color: _onDark),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _buildRowsCard(3),
                const SizedBox(height: 16),
                _buildRowsCard(4),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  /// A titled card with [rowCount] icon rows.
  Widget _buildRowsCard(int rowCount) => SkeletonCard(
    radius: AppTheme.cardRadius,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBlock(width: 130, height: 15),
        const SizedBox(height: 6),
        for (var row = 0; row < rowCount; row++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: SkeletonIconRow(iconSize: 36, titleWidth: 70, lineCount: 1),
          ),
      ],
    ),
  );
}
