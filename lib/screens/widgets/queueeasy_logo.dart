import 'dart:math' as math;
import 'package:flutter/material.dart';

// ─── QueueEasy logo ───────────────────────────────────────────────────────────
//
// The emblem PNGs are cut from the QueueEasy gold logo (plate rings, spoon, fork, Q, steam).
// They all share one canvas, so stacking them rebuilds the full emblem.

/// Width ÷ height of the emblem images.
const double queueEasyEmblemAspectRatio = 332 / 234;

/// Width ÷ height of the "QUEUEEASY · SINCE 2026" wordmark image.
const double queueEasyWordmarkAspectRatio = 382 / 100;

/// Every logo image the splash shows, so they can be decoded before the intro starts.
const _logoAssets = [
  'assets/images/queueeasy_emblem.png',
  'assets/images/splash/wordmark.png',
  'assets/images/splash/emblem_rings.png',
  'assets/images/splash/emblem_spoon.png',
  'assets/images/splash/emblem_fork.png',
  'assets/images/splash/emblem_q.png',
  'assets/images/splash/emblem_steam.png',
];

/// Decodes all logo images into the image cache.
Future<void> precacheQueueEasyLogo(BuildContext context) async {
  await Future.wait([for (final asset in _logoAssets) precacheImage(AssetImage(asset), context)]);
}

/// Plain (not animated) QueueEasy emblem.
class QueueEasyEmblem extends StatelessWidget {
  final double width;

  const QueueEasyEmblem({super.key, required this.width});

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/queueeasy_emblem.png',
        width: width,
        height: width / queueEasyEmblemAspectRatio,
        filterQuality: FilterQuality.high,
      );
}

/// The "QUEUEEASY · SINCE 2026" wordmark from the logo.
class QueueEasyWordmark extends StatelessWidget {
  final double width;

  const QueueEasyWordmark({super.key, required this.width});

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/splash/wordmark.png',
        width: width,
        height: width / queueEasyWordmarkAspectRatio,
        filterQuality: FilterQuality.high,
        semanticLabel: 'QueueEasy',
      );
}

/// Emblem that builds itself as [progress] goes from 0 to 1:
/// rings draw round → spoon and fork slide in → Q pops → steam rises.
class QueueEasyEmblemBuildUp extends StatelessWidget {
  final double progress;
  final double width;

  const QueueEasyEmblemBuildUp({super.key, required this.progress, required this.width});

  // Plate centre inside the emblem image, as an Alignment.
  static const _plateCentre = Alignment(0.012, 0.051);
  // Steam occupies the top 109 of the 234 image rows.
  static const _steamBottom = 109 / 234;

  /// Maps [progress] into one step's own 0→1 between [start] and [end].
  double _step(double start, double end, Curve curve) =>
      curve.transform(((progress - start) / (end - start)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final rings = _step(0.00, 0.45, Curves.easeInOutCubic);
    final spoon = _step(0.25, 0.60, Curves.easeOutCubic);
    final fork = _step(0.28, 0.63, Curves.easeOutCubic);
    final letterQ = _step(0.55, 0.78, Curves.easeOutBack);
    final steam = _step(0.68, 1.00, Curves.easeOutCubic);
    final slide = width * 0.35;

    return SizedBox(
      width: width,
      height: width / queueEasyEmblemAspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Rings draw clockwise from 12 o'clock around the plate centre.
          if (rings >= 1)
            _layer('rings')
          else
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => SweepGradient(
                center: _plateCentre,
                stops: [rings, rings],
                colors: const [Colors.black, Colors.transparent],
                transform: const GradientRotation(-math.pi / 2),
              ).createShader(bounds),
              child: _layer('rings'),
            ),
          Opacity(
            opacity: spoon,
            child: Transform.translate(offset: Offset(-slide * (1 - spoon), 0), child: _layer('spoon')),
          ),
          Opacity(
            opacity: fork,
            child: Transform.translate(offset: Offset(slide * (1 - fork), 0), child: _layer('fork')),
          ),
          Opacity(
            opacity: letterQ.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: letterQ,
              alignment: const Alignment(-0.01, 0.45),
              child: _layer('q'),
            ),
          ),
          // Steam is revealed from the bottom up.
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) {
              final cut = _steamBottom * (1 - steam);
              return LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [cut, cut],
                colors: const [Colors.transparent, Colors.black],
              ).createShader(bounds);
            },
            child: _layer('steam'),
          ),
        ],
      ),
    );
  }

  Widget _layer(String name) => Image.asset(
        'assets/images/splash/emblem_$name.png',
        fit: BoxFit.fill,
        filterQuality: FilterQuality.high,
      );
}
