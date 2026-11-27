import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';

/// Pulses its child while a screen loads, the same way on every screen.
/// Screen readers hear [label] once instead of every grey block.
/// With "Remove animations" turned on, the blocks stay still.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
        child: widget.child,
      ),
    ),
  );
}

/// One rounded cream placeholder block.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({
    this.width = double.infinity,
    required this.height,
    this.radius = 6,
    this.color = AppTheme.creamShade,
    super.key,
  });

  /// A round block, e.g. an avatar.
  const SkeletonBlock.circle({
    required double size,
    this.color = AppTheme.creamShade,
    super.key,
  }) : width = size,
       height = size,
       radius = size / 2;

  final double width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// White rounded card with the soft border used by real cards.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
    this.margin = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFF0E6DC)),
    ),
    child: child,
  );
}

/// Icon tile with a title line and two text lines, like a list or detail row.
class SkeletonIconRow extends StatelessWidget {
  const SkeletonIconRow({
    this.iconSize = 44,
    this.titleWidth = 150,
    this.lineCount = 2,
    this.trailing,
    super.key,
  });

  final double iconSize;
  final double titleWidth;
  final int lineCount;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SkeletonBlock(width: iconSize, height: iconSize, radius: iconSize * 0.32),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: titleWidth, height: 13),
            for (var line = 0; line < lineCount; line++) ...[
              SizedBox(height: line == 0 ? 9 : 6),
              SkeletonBlock(width: line == lineCount - 1 && lineCount > 1 ? 180 : double.infinity, height: 10),
            ],
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 12), trailing!],
    ],
  );
}
