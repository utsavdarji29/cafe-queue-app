import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder QR page on the dark background: heading, availability banner, the QR card and
/// the action buttons.
class QrCodeSkeleton extends StatelessWidget {
  const QrCodeSkeleton({super.key});

  static const Color _onDark = Color(0x1FFFFFFF);

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading QR code',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        const SkeletonBlock(width: 190, height: 22, color: _onDark),
        const SizedBox(height: 8),
        const SkeletonBlock(width: 260, height: 11, color: _onDark),
        const SizedBox(height: 16),
        const SkeletonBlock(height: 62, radius: AppTheme.cardRadius, color: AppTheme.darkSurface),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
          child: const Column(
            children: [
              SkeletonBlock(width: 120, height: 22, radius: 999),
              SizedBox(height: 14),
              SkeletonBlock(width: 170, height: 22),
              SizedBox(height: 8),
              SkeletonBlock(width: 190, height: 12),
              SizedBox(height: 16),
              SkeletonBlock(width: 220, height: 220, radius: 20),
              SizedBox(height: 18),
              SkeletonBlock(width: 140, height: 13),
              SizedBox(height: 8),
              SkeletonBlock(width: 200, height: 11),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SkeletonBlock(height: 50, radius: AppTheme.buttonRadius, color: _onDark),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(child: SkeletonBlock(height: 46, radius: AppTheme.buttonRadius, color: AppTheme.darkSurface)),
            SizedBox(width: 10),
            Expanded(child: SkeletonBlock(height: 46, radius: AppTheme.buttonRadius, color: AppTheme.darkSurface)),
          ],
        ),
      ],
    ),
  );
}
