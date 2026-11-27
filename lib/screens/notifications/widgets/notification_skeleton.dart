import 'package:flutter/material.dart';

import '../../widgets/skeleton/skeleton_kit.dart';

/// Placeholder notification cards shown while notifications load.
class NotificationSkeleton extends StatelessWidget {
  const NotificationSkeleton({this.rowCount = 4, super.key});

  final int rowCount;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    label: 'Loading notifications',
    child: Column(
      children: [
        for (var index = 0; index < rowCount; index++)
          const SkeletonCard(
            margin: EdgeInsets.only(bottom: 10),
            child: SkeletonIconRow(),
          ),
      ],
    ),
  );
}
