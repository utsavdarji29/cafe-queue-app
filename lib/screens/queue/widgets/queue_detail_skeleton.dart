import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder for one queue entry: info card with its dark header, then the actions card.
class QueueDetailSkeleton extends StatelessWidget {
  const QueueDetailSkeleton({super.key});

  static const Color _onDark = Color(0x1FFFFFFF);

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading customer',
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 64),
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: AppTheme.card(shadow: null),
          child: Column(
            children: [
              Container(
                color: AppTheme.ink,
                padding: const EdgeInsets.all(20),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBlock(width: 40, height: 12, color: _onDark),
                          SizedBox(height: 8),
                          SkeletonBlock(width: 150, height: 22, color: _onDark),
                        ],
                      ),
                    ),
                    SkeletonBlock(width: 84, height: 28, radius: 999, color: _onDark),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (var row = 0; row < 5; row++) ...[
                      if (row > 0) const SizedBox(height: 20),
                      const Row(
                        children: [
                          SkeletonBlock(width: 32, height: 32, radius: 12),
                          SizedBox(width: 10),
                          SkeletonBlock(width: 90, height: 11),
                          Spacer(),
                          SkeletonBlock(width: 70, height: 13),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SkeletonCard(
          radius: AppTheme.cardRadius,
          child: Column(
            children: [
              SkeletonBlock(height: 50, radius: AppTheme.buttonRadius),
              SizedBox(height: 10),
              SkeletonBlock(height: 50, radius: AppTheme.buttonRadius),
              SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: SkeletonBlock(height: 42, radius: AppTheme.buttonRadius)),
                  SizedBox(width: 8),
                  Expanded(child: SkeletonBlock(height: 42, radius: AppTheme.buttonRadius)),
                  SizedBox(width: 8),
                  Expanded(child: SkeletonBlock(height: 42, radius: AppTheme.buttonRadius)),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
