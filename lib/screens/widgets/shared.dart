import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_config.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import 'queueeasy_logo.dart';

// ─── Bottom Navigation ────────────────────────────────────────────────────────

class BottomNav extends ConsumerWidget {
  /// Height of the bar above the system navigation area (toasts float just above it).
  static const double height = 80;

  /// Pages that show this bar, so a toast knows to sit above it.
  static const tabRoutes = {'/dashboard', '/queue', '/qr-code', '/profile'};

  final int currentIndex;
  const BottomNav({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only the two values the bar shows, so other profile or login changes do not redraw it.
    final logoUrl  = ref.watch(profileProvider.select((p) => p.valueOrNull?.logoUrl));
    final cafeName = ref.watch(authProvider.select((a) => a.valueOrNull?.cafeName)) ?? '';

    const routes = ['/dashboard', '/queue', '/qr-code', '/profile'];
    final items = <(Widget, Widget, String)>[
      (const Icon(Icons.dashboard_outlined), const Icon(Icons.dashboard_rounded), 'Dashboard'),
      (const Icon(Icons.list_alt_outlined), const Icon(Icons.list_alt_rounded), 'Queue'),
      (const Icon(Icons.qr_code_outlined), const Icon(Icons.qr_code_rounded), 'QR Code'),
      (
        _NavProfileAvatar(logoUrl: logoUrl, cafeName: cafeName, selected: false),
        _NavProfileAvatar(logoUrl: logoUrl, cafeName: cafeName, selected: true),
        'Profile',
      ),
    ];

    // No pill behind the active tab; its filled icon and bold brown label mark it.
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: BottomNav.height,
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavItem(
                  icon:         items[i].$1,
                  selectedIcon: items[i].$2,
                  label:        items[i].$3,
                  selected:     i == currentIndex,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (i != currentIndex) context.go(routes[i]);
                  },
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ─── Bottom nav item ──────────────────────────────────────────────────────────

/// One bottom menu tab. When it becomes the active tab, its icon and label do a small
/// "bubble" pop and a soft circle swells out behind the icon and fades.
class _NavItem extends StatefulWidget {
  final Widget icon;
  final Widget selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1, // at rest unless it plays
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.85, end: 1.15).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.15, end: 0.97).chain(CurveTween(curve: Curves.easeInOut)), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.97, end: 1.0).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
  ]).animate(_pop);

  late final Animation<double> _bubble = CurvedAnimation(parent: _pop, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    // Each tab screen builds its own menu, so the newly opened tab plays here.
    if (widget.selected) WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void didUpdateWidget(_NavItem old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _play();
  }

  void _play() {
    if (!mounted || MediaQuery.of(context).disableAnimations) return;
    _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final color = selected ? AppTheme.brown : AppTheme.brown.withValues(alpha: 0.5);

    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _pop,
          builder: (context, child) => Transform.scale(
            scale: selected ? _scale.value : 1,
            child: child,
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(
              width: 48,
              height: 32,
              child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                if (selected)
                  AnimatedBuilder(
                    animation: _bubble,
                    builder: (context, _) {
                      final t = _bubble.value;
                      if (t >= 1) return const SizedBox.shrink();
                      return Transform.scale(
                        scale: 0.5 + t * 0.9,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.amber.withValues(alpha: 0.28 * (1 - t)),
                          ),
                        ),
                      );
                    },
                  ),
                IconTheme(
                  data: IconThemeData(color: color, size: 22),
                  child: selected ? widget.selectedIcon : widget.icon,
                ),
              ]),
            ),
            const SizedBox(height: 4),
            Text(
              widget.label,
              maxLines: 1,
              style: AppTheme.sans(11, weight: selected ? FontWeight.w700 : FontWeight.w500, color: color),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Nav bar profile avatar ───────────────────────────────────────────────────

class _NavProfileAvatar extends StatelessWidget {
  final String? logoUrl;
  final String  cafeName;
  final bool    selected;

  const _NavProfileAvatar({
    required this.logoUrl,
    required this.cafeName,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final initial = cafeName.isNotEmpty ? cafeName[0].toUpperCase() : 'C';
    final size    = 26.0;

    Widget inner = logoUrl != null
        ? Image.network(
            logoUrl!.startsWith('http')
                ? logoUrl!
                : '${AppConfig.uploadsBaseUrl}$logoUrl',
            width:  size,
            height: size,
            fit:    BoxFit.cover,
            errorBuilder: (_, __, ___) => _initial(initial, size),
          )
        : _initial(initial, size);

    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: AppTheme.brown, width: 2)
            : Border.all(color: AppTheme.brown.withValues(alpha: 0.25), width: 1.5),
      ),
      child: ClipOval(child: inner),
    );
  }

  Widget _initial(String letter, double size) {
    return Container(
      width:  size,
      height: size,
      color:  AppTheme.brownLite,
      alignment: Alignment.center,
      child: Text(
        letter,
        style: AppTheme.serif(11, color: AppTheme.brown, weight: FontWeight.w700),
      ),
    );
  }
}

// ─── App Snack Bar (bottom toast) ─────────────────────────────────────────────

/// The app's one toast: a short message that floats at the bottom of every screen.
///
/// - Sits just above the bottom menu on the tab screens, at the bottom elsewhere, and above the
///   keyboard while it is open (same place as the Undo bar).
/// - Shown above sheets and dialogs too, so a message from an open sheet is never hidden.
/// - A small dark pill with a coloured icon (green ✓ done, red ! problem, caramel i info).
/// - One at a time: a new message replaces the current one. Tap or swipe it away to close early.
class AppSnackBar {
  AppSnackBar._();

  static OverlayEntry? _current;
  static GoRouter? _router;
  static const Duration _visibleFor = Duration(milliseconds: 3200);

  /// Set once by the app router: toasts then draw on the app's top layer and know the current page,
  /// whatever context they are called with (even one above the navigator or already closed).
  static void attachRouter(GoRouter router) => _router = router;

  static void success(BuildContext context, String message) =>
      _show(context, message, const Color(0xFF7BD49B), Icons.check_circle_rounded);

  static void error(BuildContext context, String message) =>
      _show(context, message, const Color(0xFFFF8A80), Icons.error_rounded);

  static void info(BuildContext context, String message) =>
      _show(context, message, AppTheme.amber, Icons.info_rounded);

  /// Closes the current toast at once (for example when the Undo bar takes its place).
  static void dismiss() {
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
  }

  static void _show(BuildContext context, String message, Color color, IconData icon) {
    dismiss();
    final router = _router;
    final overlay = router?.routerDelegate.navigatorKey.currentState?.overlay ??
        (context.mounted ? Overlay.maybeOf(context, rootOverlay: true) : null);
    if (overlay == null) return;
    // Read now: the calling screen may close right after (e.g. "Customer added" then back).
    // The top-most page (a pushed page such as Settings reports its own path, not the tab under it).
    final path = router?.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation;
    final aboveBottomNav = BottomNav.tabRoutes.contains(path);

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastWidget(
        message: message,
        color: color,
        icon: icon,
        aboveBottomNav: aboveBottomNav,
        onDismiss: () {
          if (entry.mounted) entry.remove();
          if (identical(_current, entry)) _current = null;
        },
      ),
    );
    _current = entry;
    // Called from a build (rare): insert after the frame, when the overlay may change.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (identical(_current, entry) && overlay.mounted) overlay.insert(entry);
      });
    } else {
      overlay.insert(entry);
    }
  }
}

class _ToastWidget extends StatefulWidget {
  final String message;
  final Color color;
  final IconData icon;
  final bool aboveBottomNav;
  final VoidCallback onDismiss;

  const _ToastWidget({
    required this.message,
    required this.color,
    required this.icon,
    required this.aboveBottomNav,
    required this.onDismiss,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    _timer = Timer(AppSnackBar._visibleFor, _dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted || _closing) return;
    _closing = true;
    _timer?.cancel();
    await _ctrl.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final bar = media.padding.bottom + (widget.aboveBottomNav ? BottomNav.height : 0);
    final bottom = (keyboard > bar ? keyboard : bar) + 16;

    return Positioned(
      left: 16,
      right: 16,
      bottom: bottom,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: Dismissible(
            key: const ValueKey('app-toast'),
            direction: DismissDirection.horizontal,
            onDismissed: (_) => widget.onDismiss(),
            // A compact pill, only as wide as its text (up to 420), centred like a phone toast.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Semantics(
                  liveRegion: true,
                  button: true,
                  hint: 'Tap to close',
                  child: GestureDetector(
                    onTap: _dismiss,
                    child: Material(
                      color: AppTheme.brownDark.withValues(alpha: 0.94),
                      elevation: 4,
                      shadowColor: Colors.black.withValues(alpha: 0.3),
                      // Fully round on one line, still neat when a long message wraps to two.
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 18, 10),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(widget.icon, color: widget.color, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.sans(13.5, weight: FontWeight.w600, color: Colors.white),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Status Chip ──────────────────────────────────────────────────────────────

class StatusChip extends StatelessWidget {
  final String status;
  final bool onDark;
  const StatusChip({super.key, required this.status, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      'waiting' => (const Color(0xFFB85C00), 'Waiting'),
      'next' => (const Color(0xFFD08A3F), 'Next'),
      'called' => (AppTheme.success, 'Called'),
      'seated' => (const Color(0xFF1565C0), 'Seated'),
      'cancelled' => (const Color(0xFF9E9E9E), 'Cancelled'),
      'skipped' => (const Color(0xFF9E9E9E), 'Skipped'),
      'no_show' => (const Color(0xFF9E9E9E), 'No Show'),
      _ => (const Color(0xFF9E9E9E), status),
    };

    if (onDark) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

// ─── Branded loader ───────────────────────────────────────────────────────────

/// Loading indicator: the QueueEasy emblem builds itself, holds, fades and repeats.
class BrandedLoader extends StatefulWidget {
  final double size;

  const BrandedLoader({super.key, this.size = 96});

  @override
  State<BrandedLoader> createState() => _BrandedLoaderState();
}

class _BrandedLoaderState extends State<BrandedLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _loopCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void dispose() {
    _loopCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: Center(
        child: AnimatedBuilder(
          animation: _loopCtrl,
          builder: (_, _) {
            final t = _loopCtrl.value;
            // Build 0–55 %, hold, fade out 80–100 %.
            final buildUp = (t / 0.55).clamp(0.0, 1.0);
            final fadeOut = 1 - Curves.easeInOut.transform(((t - 0.80) / 0.20).clamp(0.0, 1.0));
            return Opacity(
              opacity: fadeOut,
              child: QueueEasyEmblemBuildUp(progress: buildUp, width: widget.size),
            );
          },
        ),
      ),
    );
  }
}


class BrandedLoadingPanel extends StatelessWidget {
  final String message;
  final String? subtitle;

  const BrandedLoadingPanel({
    super.key,
    this.message = 'Navigating to Splash Screen...',
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                child: Container(color: const Color(0xD9FBF7F1)),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandedLoader(size: 96),
                const SizedBox(height: 20),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTheme.serif(
                    14,
                    weight: FontWeight.w700,
                    color: AppTheme.brownDark,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  (subtitle ?? 'SYNCING DB CONTEXT').toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppTheme.mono(
                    10,
                    weight: FontWeight.w700,
                    color: AppTheme.amber,
                  ).copyWith(letterSpacing: 2.0),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Auth brand header (shared by login + reset password screens) ─────────────

/// QueueEasy emblem + wordmark + tagline pill.
/// Identical to the login screen header — use on any public-facing auth screen.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QueueEasyEmblem(width: 112),
          SizedBox(height: 6),
          QueueEasyWordmark(width: 190),
          SizedBox(height: 7),
          _TaglinePill(),
        ],
      ),
    );
  }
}

/// "YOUR QUEUE YOUR CONTROL" pill under the auth logo.
class _TaglinePill extends StatelessWidget {
  const _TaglinePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color:        Colors.white.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(999),
        border:       Border.all(color: const Color(0xFFE8D9CD)),
      ),
      child: Text(
        'YOUR QUEUE YOUR CONTROL',
        textAlign: TextAlign.center,
        style: AppTheme.sans(
          10,
          weight:        FontWeight.w800,
          color:         AppTheme.brown.withValues(alpha: 0.76),
          letterSpacing: 1.45,
        ),
      ),
    );
  }
}

// ─── App version footer ───────────────────────────────────────────────────────

/// Shows "v{version} · {year}  Built with ♥ · QueueEasy"
/// Reads the real version from pubspec via package_info_plus.
class AppVersionFooter extends StatefulWidget {
  const AppVersionFooter({super.key});

  @override
  State<AppVersionFooter> createState() => _AppVersionFooterState();
}

class _AppVersionFooterState extends State<AppVersionFooter> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    });
  }

  @override
  Widget build(BuildContext context) {
    final year = DateTime.now().year;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_version.isNotEmpty)
          Text(
            'v$_version · $year',
            style: TextStyle(
              fontSize:      11,
              fontWeight:    FontWeight.w600,
              color:         AppTheme.brown.withValues(alpha: 0.45),
              letterSpacing: 0.4,
            ),
          ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Built with ',
              style: TextStyle(
                fontSize:   11,
                color:      AppTheme.brown.withValues(alpha: 0.4),
                fontWeight: FontWeight.w500,
              ),
            ),
            Icon(Icons.favorite_rounded, size: 11, color: AppTheme.amber),
            Text(
              ' by QueueEasy',
              style: TextStyle(
                fontSize:   11,
                color:      AppTheme.brown.withValues(alpha: 0.4),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const DeveloperCredit(),
      ],
    );
  }
}

/// "Developed by [V] Vivan Web Solution Pvt. Ltd." — same credit as the admin panel; opens the company site.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({super.key});

  static final Uri companySite = Uri.parse('https://vivanwebsolution.com');

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: 'Developed by Vivan Web Solution Pvt. Ltd.',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => launchUrl(companySite, mode: LaunchMode.externalApplication),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          // Shrinks on narrow phones or large text sizes instead of overflowing.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Developed by ',
                  style: TextStyle(fontSize: 11, color: AppTheme.brown.withValues(alpha: 0.55), fontWeight: FontWeight.w500),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Image.asset('assets/images/vivan_mark.png', width: 14, height: 14, filterQuality: FilterQuality.high),
                ),
                const SizedBox(width: 5),
                const Text(
                  'Vivan Web Solution Pvt. Ltd.',
                  style: TextStyle(fontSize: 11, color: AppTheme.brown, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
