import 'package:flutter/material.dart';

import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder QR page: heading, the QR card and the share and download buttons.
class QrCodeSkeleton extends StatelessWidget {
  const QrCodeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading QR code',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: const [
        SkeletonBlock(width: 180, height: 18),
        SizedBox(height: 10),
        SkeletonBlock(height: 11),
        SizedBox(height: 6),
        SkeletonBlock(width: 220, height: 11),
        SizedBox(height: 28),
        SkeletonCard(
          radius: 24,
          padding: EdgeInsets.all(24),
          child: Column(
            children: [
              SkeletonBlock.circle(size: 52),
              SizedBox(height: 12),
              SkeletonBlock(width: 140, height: 16),
              SizedBox(height: 20),
              SkeletonBlock(width: 210, height: 210, radius: 16),
              SizedBox(height: 18),
              SkeletonBlock(width: 160, height: 11),
            ],
          ),
        ),
        SizedBox(height: 28),
        Row(
          children: [
            Expanded(child: SkeletonBlock(height: 50, radius: 12)),
            SizedBox(width: 10),
            Expanded(child: SkeletonBlock(height: 50, radius: 12)),
          ],
        ),
        SizedBox(height: 20),
        SkeletonBlock(height: 52, radius: 12),
      ],
    ),
  );
}
