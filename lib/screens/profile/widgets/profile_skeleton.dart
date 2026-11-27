import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder profile: dark hero with avatar ring, then the details and account cards.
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
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0D0503), Color(0xFF2A1208), Color(0xFF5C3520), Color(0xFF7B5A3E)],
              stops: [0.0, 0.25, 0.7, 1.0],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(44)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Profile', style: AppTheme.serif(22, color: Colors.white)),
                  ),
                  const SizedBox(height: 28),
                  const SkeletonBlock.circle(size: 118, color: _onDark),
                  const SizedBox(height: 18),
                  const SkeletonBlock(width: 160, height: 20, color: _onDark),
                  const SizedBox(height: 10),
                  const SkeletonBlock(width: 90, height: 24, radius: 20, color: _onDark),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(),
              const SizedBox(height: 10),
              _buildRowsCard(4),
              const SizedBox(height: 24),
              _buildSectionTitle(),
              const SizedBox(height: 10),
              _buildRowsCard(2),
            ],
          ),
        ),
      ],
    ),
  );

  /// Icon tile and title, like a profile section header.
  Widget _buildSectionTitle() => const Row(
    children: [
      SkeletonBlock(width: 36, height: 36, radius: 10),
      SizedBox(width: 10),
      SkeletonBlock(width: 130, height: 15),
    ],
  );

  /// A card with [rowCount] label/value rows.
  Widget _buildRowsCard(int rowCount) => SkeletonCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Column(
      children: [
        for (var row = 0; row < rowCount; row++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: SkeletonIconRow(iconSize: 36, titleWidth: 70, lineCount: 1),
          ),
      ],
    ),
  );
}
