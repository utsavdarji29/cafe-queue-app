import 'package:flutter/material.dart';

import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder queue cards for today's queue and the history list.
class QueueListSkeleton extends StatelessWidget {
  const QueueListSkeleton({required this.label, this.cardCount = 5, super.key});

  final String label;
  final int cardCount;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: label,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [for (var index = 0; index < cardCount; index++) const _QueueCardSkeleton()],
    ),
  );
}

/// Same shape as a queue card: status stripe, number, name, chip and two buttons.
class _QueueCardSkeleton extends StatelessWidget {
  const _QueueCardSkeleton();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFF4E7D8)),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: const IntrinsicHeight(
        child: Row(
          children: [
            SkeletonBlock(width: 4, height: double.infinity, radius: 0),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SkeletonBlock(width: 44, height: 44, radius: 12),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBlock(width: 120, height: 14),
                              SizedBox(height: 8),
                              SkeletonBlock(width: 90, height: 10),
                            ],
                          ),
                        ),
                        SkeletonBlock(width: 64, height: 22, radius: 20),
                      ],
                    ),
                    SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: SkeletonBlock(height: 34, radius: 10)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBlock(height: 34, radius: 10)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
