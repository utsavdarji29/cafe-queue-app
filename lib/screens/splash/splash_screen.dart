import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../widgets/shared.dart';

// ─── Coffee Bean Logo — Draw-on Animation ────────────────────────────────────
//
// Halo    0s → ∞          Dotted amber ring rotates continuously (20 s/rev)
// Phase 1 0ms   → 600ms   Dotted ring fades in  (opacity 0 → 1)
// Phase 2 350ms → 1300ms  Bean outline draws itself via pathLength
//                          ease: cubic-bezier(0.33, 0.66, 0.66, 1)
// Phase 3 1100ms → 1600ms Center crease draws itself via pathLength
// Phase 4 1450ms → 1950ms Bean interior fills in  opacity 0 → 1
// Phase 5 1600ms → 1900ms Amber dot scale pulse  0 → 1.2 → 1
// Phase 6 1850ms → 2150ms Soft amber glow pulse
// Phase 7 1950ms → 2400ms "Cafe Queue" wordmark slides up + fades in
// Phase 8 2200ms → 2500ms Subtitle fades to 0.6
// Navigate when the animation ends (2500 ms) and the saved login is read
// ─────────────────────────────────────────────────────────────────────────────

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // ← two controllers need TickerProviderStateMixin

  // ── Halo: 20-second infinite rotation ─────────────────────────────────────
  late final AnimationController _haloCtrl;

  // ── Main: 2500-ms run-once orchestration ──────────────────────────────────
  late final AnimationController _mainCtrl;

  late final Animation<double> _ringOpacity; // Phase 1
  late final Animation<double> _beanProgress; // Phase 2
  late final Animation<double> _creaseProgress; // Phase 3
  late final Animation<double> _fillOpacity; // Phase 4
  late final Animation<double> _dotScale; // Phase 5
  late final Animation<double> _glowOpacity; // Phase 6
  late final Animation<double> _wordmarkOp; // Phase 7
  late final Animation<double> _wordmarkY; // Phase 7
  late final Animation<double> _subtitleOp; // Phase 8

  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();

    // Halo rotates forever — slow, elegant 20 s per revolution
    _haloCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Main orchestration: 2500 ms, one-shot
    _mainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Phase 1 — dotted ring fades in, 0→600ms
    _ringOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.000, 0.240, curve: Curves.easeOut),
      ),
    );

    // Phase 2 — bean outline pathLength 0→1, 350→1300ms
    _beanProgress = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.140, 0.520, curve: Cubic(0.33, 0.66, 0.66, 1.0)),
    );

    // Phase 3 — crease pathLength 0→1, 1100→1600ms
    _creaseProgress = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.440, 0.640, curve: Cubic(0.33, 0.66, 0.66, 1.0)),
    );

    // Phase 4 — fill, 1450→1950ms (begins AFTER bean outline is complete)
    _fillOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.580, 0.780, curve: Curves.easeInOut),
      ),
    );

    // Phase 5 — dot scale pulse, 1600→1900ms
    _dotScale =
        TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween(
              begin: 0.0,
              end: 1.2,
            ).chain(CurveTween(curve: Curves.easeOut)),
            weight: 68,
          ),
          TweenSequenceItem(
            tween: Tween(
              begin: 1.2,
              end: 1.0,
            ).chain(CurveTween(curve: Curves.easeInOut)),
            weight: 32,
          ),
        ]).animate(
          CurvedAnimation(
            parent: _mainCtrl,
            curve: const Interval(0.640, 0.760),
          ),
        );

    // Phase 6 — glow pulse, 1850→2150ms
    _glowOpacity =
        TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween(
              begin: 0.0,
              end: 1.0,
            ).chain(CurveTween(curve: Curves.easeOut)),
            weight: 50,
          ),
          TweenSequenceItem(
            tween: Tween(
              begin: 1.0,
              end: 0.30,
            ).chain(CurveTween(curve: Curves.easeIn)),
            weight: 50,
          ),
        ]).animate(
          CurvedAnimation(
            parent: _mainCtrl,
            curve: const Interval(0.740, 0.860),
          ),
        );

    // Phase 7 — wordmark, 1950→2400ms
    _wordmarkOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.780, 0.960, curve: Curves.easeOut),
      ),
    );
    _wordmarkY = Tween<double>(begin: 14.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(
          0.780,
          0.960,
          curve: Cubic(0.33, 0.66, 0.66, 1.0),
        ),
      ),
    );

    // Phase 8 — subtitle, 2200→2500ms
    _subtitleOp = Tween<double>(begin: 0.0, end: 0.6).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.880, 1.000, curve: Curves.easeOut),
      ),
    );

    _navigateWhenReady();
  }

  /// Leaves as soon as the animation has played and the saved login is read (no fixed extra wait).
  /// The dashboard starts loading meanwhile, so its numbers are usually ready on arrival.
  Future<void> _navigateWhenReady() async {
    // Plays the one-shot animation while the saved login is read.
    final animation = _mainCtrl.forward().orCancel.catchError((_) {});
    final auth = await ref.read(authProvider.future).catchError((_) => const AuthState.unauthenticated());
    if (mounted && auth.status == AuthStatus.authenticated) {
      ref.read(dashboardProvider);
    }
    await animation;
    _navigate();
  }

  void _navigate() {
    if (!mounted) return;
    final isAuth =
        ref.read(authProvider).valueOrNull?.status == AuthStatus.authenticated;
    context.go(isAuth ? '/dashboard' : '/login');
  }

  @override
  void dispose() {
    _haloCtrl.dispose();
    _mainCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.creamShade,
      body: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([_haloCtrl, _mainCtrl]),
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: CustomPaint(
                  painter: _BeanPainter(
                    // Halo
                    haloAngle: _haloCtrl.value * 2 * math.pi,
                    ringOpacity: _ringOpacity.value,
                    // Logo drawing
                    beanProgress: _beanProgress.value,
                    creaseProgress: _creaseProgress.value,
                    fillOpacity: _fillOpacity.value,
                    dotScale: _dotScale.value,
                    glowOpacity: _glowOpacity.value,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Opacity(
                opacity: _wordmarkOp.value,
                child: Transform.translate(
                  offset: Offset(0, _wordmarkY.value),
                  child: Text(
                    'Cafe Queue',
                    style: AppTheme.serif(
                      40,
                      weight: FontWeight.w700,
                      color: AppTheme.brownDark,
                      letterSpacing: -0.3,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Opacity(
                opacity: _subtitleOp.value,
                child: const Text(
                  'Your Queue. Your Control.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.brown,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Opacity(
                opacity: _subtitleOp.value,
                child: const AppVersionFooter(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Painter
// ─────────────────────────────────────────────────────────────────────────────

class _BeanPainter extends CustomPainter {
  // Halo
  final double haloAngle;
  final double ringOpacity;
  // Drawing phases
  final double beanProgress;
  final double creaseProgress;
  final double fillOpacity;
  final double dotScale;
  final double glowOpacity;

  const _BeanPainter({
    required this.haloAngle,
    required this.ringOpacity,
    required this.beanProgress,
    required this.creaseProgress,
    required this.fillOpacity,
    required this.dotScale,
    required this.glowOpacity,
  });

  // ── Reference geometry (200 × 200 canvas) ─────────────────────────────────
  static const double _cx = 100.0;
  static const double _cy = 100.0;
  static const double _cr = 200 * 0.46; // ring / circle radius  = 92
  static const double _bh = 200 * 0.36; // bean half-height      = 72
  static const double _bw = 200 * 0.25; // bean half-width       = 50
  static const double _sw = 200 * 0.038; // bean stroke width     = 7.6
  static const double _rot = -0.36; // bean tilt (radians)
  static const double _dx = _cx + 200 * 0.11; // amber dot x       = 122
  static const double _dy = _cy + 200 * 0.17; // amber dot y       = 134
  static const double _dr = 200 * 0.045; // amber dot radius      = 9

  // ── Pre-built paths in bean-local frame (origin 0,0 before rotation) ──────

  static final Path _beanPath = () {
    final p = Path();
    p.moveTo(0, -_bh);
    p.cubicTo(_bw, -_bh * 0.7, _bw, _bh * 0.7, 0, _bh);
    p.cubicTo(-_bw, _bh * 0.7, -_bw, -_bh * 0.7, 0, -_bh);
    p.close();
    return p;
  }();

  static final Path _creasePath = () {
    final p = Path();
    p.moveTo(0, -_bh);
    p.cubicTo(_bw * 0.55, -_bh * 0.3, _bw * 0.55, _bh * 0.3, 0, _bh);
    return p;
  }();

  // ── Paint ─────────────────────────────────────────────────────────────────

  @override
  void paint(Canvas canvas, Size size) {
    _paintGlow(canvas); // blurred ambient halo (phase 6)
    _paintDottedRing(canvas); // rotating dotted ring (halo + phase 1 fade-in)
    _paintBeanFill(canvas); // interior fill (phase 4)
    _paintBeanOutline(canvas); // outline draws itself (phase 2)
    _paintCrease(canvas); // crease draws itself (phase 3)
    _paintDot(canvas); // amber dot pops (phase 5)
  }

  // Soft amber glow — drawn before everything so it sits behind
  void _paintGlow(Canvas canvas) {
    if (glowOpacity <= 0) return;
    canvas.drawCircle(
      const Offset(_cx, _cy),
      _bh * 1.15,
      Paint()
        ..color = AppTheme.amber.withValues(alpha: 0.22 * glowOpacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );
  }

  // ── Rotating dotted ring ───────────────────────────────────────────────────
  // Tiny amber dash segments, uniformly spaced, rotating at 1 rev/20 s.
  // Fades in over Phase 1 (0→600ms) then continues spinning indefinitely.
  void _paintDottedRing(Canvas canvas) {
    if (ringOpacity <= 0) return;

    const int dashCount = 112;
    const double dashSweep = 0.017;
    final ringRect = Rect.fromCircle(
      center: const Offset(_cx, _cy),
      radius: _cr,
    );

    final paint = Paint()
      ..color = AppTheme.amber.withValues(alpha: 0.48 * ringOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i / dashCount) * 2 * math.pi + haloAngle;
      canvas.drawArc(ringRect, startAngle, dashSweep, false, paint);
    }
  }

  // Bean interior fill (appears after outline is complete)
  void _paintBeanFill(Canvas canvas) {
    if (fillOpacity <= 0) return;
    canvas.save();
    canvas.translate(_cx, _cy);
    canvas.rotate(_rot);
    canvas.drawPath(
      _beanPath,
      Paint()
        ..color = AppTheme.brown.withValues(alpha: fillOpacity)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  // Bean outline draws itself stroke-by-stroke
  void _paintBeanOutline(Canvas canvas) {
    if (beanProgress <= 0) return;
    // Outline fades out gracefully as fill takes over
    final strokeOpacity = (1.0 - fillOpacity).clamp(0.0, 1.0);
    if (strokeOpacity <= 0) return;

    final metrics = _beanPath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final seg = metrics.first;

    canvas.save();
    canvas.translate(_cx, _cy);
    canvas.rotate(_rot);
    canvas.drawPath(
      seg.extractPath(0, seg.length * beanProgress),
      Paint()
        ..color = AppTheme.brown.withValues(alpha: strokeOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _sw
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  // Center crease draws itself; colour transitions brown → cream as fill appears
  void _paintCrease(Canvas canvas) {
    if (creaseProgress <= 0) return;
    final metrics = _creasePath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final seg = metrics.first;

    canvas.save();
    canvas.translate(_cx, _cy);
    canvas.rotate(_rot);
    canvas.drawPath(
      seg.extractPath(0, seg.length * creaseProgress),
      Paint()
        ..color = Color.lerp(AppTheme.brown, AppTheme.cream, fillOpacity)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = _sw * 0.70
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  // Amber dot pops in with overshoot scale + glow
  void _paintDot(Canvas canvas) {
    if (dotScale <= 0) return;

    // Soft outer glow
    canvas.drawCircle(
      const Offset(_dx, _dy),
      _dr * dotScale * 2.8,
      Paint()
        ..color = AppTheme.amber.withValues(alpha: 0.22 * dotScale)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Solid amber core
    canvas.drawCircle(
      const Offset(_dx, _dy),
      _dr * dotScale,
      Paint()..color = AppTheme.amber,
    );

    // Specular micro-highlight
    canvas.drawCircle(
      Offset(_dx - 2.5, _dy - 2.5),
      _dr * dotScale * 0.32,
      Paint()..color = Colors.white.withValues(alpha: 0.55 * dotScale),
    );
  }

  @override
  bool shouldRepaint(_BeanPainter old) =>
      old.haloAngle != haloAngle ||
      old.ringOpacity != ringOpacity ||
      old.beanProgress != beanProgress ||
      old.creaseProgress != creaseProgress ||
      old.fillOpacity != fillOpacity ||
      old.dotScale != dotScale ||
      old.glowOpacity != glowOpacity;
}
