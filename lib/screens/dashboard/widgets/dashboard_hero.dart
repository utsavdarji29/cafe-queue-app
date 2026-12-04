import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../providers/owner_notifications_provider.dart';
import '../../widgets/qe_ui.dart';
import 'queue_open_state.dart';

/// Dark hero of the Dashboard: queue open/closed pill, cafe name, time-of-day greeting,
/// the notifications bell (with unread badge) and the cafe's initials (opens Profile).
class DashboardHero extends ConsumerWidget {
  const DashboardHero({super.key, required this.cafeName});

  final String cafeName;

  static String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  /// Two letters from the first two words ("The Coffee House" -> "TC"), one for a one-word name.
  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return 'QE';
    return words.take(2).map((w) => w.characters.first).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(ownerUnreadCountProvider).valueOrNull ?? 0;
    final open = ref.watch(queueOpenProvider).valueOrNull;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.brownDark,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppTheme.heroRadius)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (open != null) _QueueStatusPill(open: open, onTap: () => toggleQueueOpen(context, ref)),
                  Text(cafeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.sans(11.5, weight: FontWeight.w600, color: AppTheme.amber)),
                ]),
                const SizedBox(height: 10),
                Text(_greeting, style: AppTheme.serif(24, color: Colors.white, height: 1.25)),
                const SizedBox(height: 2),
                Text("Here's what's happening today.",
                    style: AppTheme.sans(13, color: Colors.white.withValues(alpha: 0.75))),
              ]),
            ),
            const SizedBox(width: 12),
            QeIconButton(
              icon: LucideIcons.bell,
              label: unread == 0 ? 'Notifications' : 'Notifications ($unread unread)',
              tone: QeTone.dark,
              iconSize: 19,
              badge: unread,
              onTap: () {
                ref.invalidate(ownerUnreadCountProvider);
                context.push('/notifications');
              },
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Profile',
              excludeSemantics: true,
              child: QePressable(
                scale: 0.92,
                onTap: () => context.go('/profile'),
                child: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.amber,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [BoxShadow(offset: Offset(0, 1), blurRadius: 3, color: Color(0x1A000000))],
                  ),
                  child: Text(_initials(cafeName), style: AppTheme.sans(13, weight: FontWeight.w800, color: AppTheme.ink)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// "Queue is Open" (green, pulsing dot) / "Queue is Closed" (red); a tap opens or closes the queue.
class _QueueStatusPill extends StatelessWidget {
  const _QueueStatusPill({required this.open, required this.onTap});

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color text, Color dot) = open
        ? (const Color(0x4D15803D), const Color(0x4D4ADE80), const Color(0xFFBBF7D0), const Color(0xFF4ADE80))
        : (const Color(0x4DDC2626), const Color(0x4DF87171), const Color(0xFFFECACA), const Color(0xFFF87171));
    return Semantics(
      button: true,
      label: open ? 'Queue is Open. Tap to close it.' : 'Queue is Closed. Tap to open it.',
      excludeSemantics: true,
      child: QePressable(
        scale: 0.95,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            PulseDot(color: dot, pulsing: open),
            const SizedBox(width: 6),
            Text(open ? 'Queue is Open' : 'Queue is Closed',
                style: AppTheme.sans(11, weight: FontWeight.w700, color: text)),
          ]),
        ),
      ),
    );
  }
}

/// 6px dot that fades in and out while [pulsing] (live status), steady otherwise.
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, required this.color, this.pulsing = true});

  final Color color;
  final bool pulsing;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900), lowerBound: 0.35);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulsing != widget.pulsing) _sync();
  }

  void _sync() {
    if (widget.pulsing) {
      _ctrl.repeat(reverse: true);
    } else {
      _ctrl
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _ctrl,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
        ),
      );
}
