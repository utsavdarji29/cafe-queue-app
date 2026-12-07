import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_theme.dart';
import '../../models/dashboard_stats.dart';
import '../../models/queue_entry.dart';
import '../../providers/auth_provider.dart';
import '../../providers/owner_notifications_provider.dart';
import '../../providers/queue_provider.dart';
import '../queue/today_queue_screen.dart' show QueueFilter, callGuestWithUndo, queueFilterProvider;
import '../widgets/live_refresh.dart';
import '../widgets/qe_ui.dart';
import '../widgets/shared.dart';
import 'widgets/dashboard_hero.dart';
import 'widgets/dashboard_skeleton.dart';
import 'widgets/next_up_card.dart';
import 'widgets/recent_activity_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with WidgetsBindingObserver, RouteAware, LiveRefresh {
  /// True while Call / Seat from the Next Up card is being saved.
  bool _acting = false;
  int _minute = DateTime.now().minute;

  /// Re-reads the numbers and today's list (Recent Activity, a called guest for Next Up) in the
  /// background; the stats error view keeps its own retry. Redraws once a minute so waits keep counting.
  @override
  void liveRefresh() {
    if (ref.read(dashboardProvider).hasValue) {
      ref.read(dashboardProvider.notifier).silentRefresh();
    }
    ref.read(queueProvider.notifier).silentRefresh();
    final now = DateTime.now().minute;
    if (now != _minute) setState(() => _minute = now);
  }

  /// Opens the Queue tab with [filter] chosen.
  void _openQueue(QueueFilter filter) {
    ref.read(queueFilterProvider.notifier).state = filter;
    context.go('/queue');
  }

  /// Calls a waiting guest (with Undo) or seats a called one, then refreshes the numbers.
  Future<void> _act(QueueEntry entry) async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      if (entry.status == 'called') {
        await ref.read(queueProvider.notifier).seat(entry.id);
      } else {
        await callGuestWithUndo(context, ref, entry);
      }
      await ref.read(dashboardProvider.notifier).reload();
    } catch (_) {
      if (mounted) AppSnackBar.error(context, 'Could not update this guest. Please try again.');
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashAsync = ref.watch(dashboardProvider);
    final cafeName = ref.watch(authProvider).valueOrNull?.cafeName ?? 'QueueEasy';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.cream,
        body: Stack(children: [
          Positioned.fill(
            child: RefreshIndicator(
              color: AppTheme.brown,
              displacement: 90,
              onRefresh: () {
                ref.invalidate(ownerUnreadCountProvider);
                return Future.wait([
                  ref.refresh(dashboardProvider.future),
                  ref.read(queueProvider.notifier).refresh(),
                ]);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  DashboardHero(cafeName: cafeName),
                  // The content overlaps the hero by 16, as in the design.
                  Transform.translate(
                    offset: const Offset(0, -16),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                      child: dashAsync.when(
                        // The hero is known before the stats arrive, so only the content shows a skeleton.
                        loading: () => const DashboardSkeleton(),
                        error: (e, _) => _errorView(e),
                        data: _content,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(right: 16, bottom: 14, child: QeAddCustomerFab(onTap: () => context.push('/queue/add'))),
        ]),
        bottomNavigationBar: const BottomNav(currentIndex: 0),
      ),
    );
  }

  Widget _content(DashboardStats stats) {
    final queue = ref.watch(queueProvider).valueOrNull;
    final waiting = stats.waiting + stats.next;
    // First waiting guest from the server; else the guest called longest ago, ready to be seated.
    final called = [...?queue?.where((e) => e.status == 'called')]
      ..sort((a, b) => (a.calledAt ?? a.createdAt).compareTo(b.calledAt ?? b.createdAt));
    final next = stats.nextCustomer ?? called.firstOrNull;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _KpiBlock(stats: stats, onOpen: _openQueue),
      const SizedBox(height: 20),
      QeSectionTitle(
        'Next Up',
        trailing: Text('$waiting waiting', style: AppTheme.sans(12, weight: FontWeight.w600, color: AppTheme.muted)),
      ),
      if (next == null)
        const NextUpEmptyCard()
      else
        NextUpCard(
          entry: next,
          busy: _acting,
          onAction: () => _act(next),
          onDetails: () => context.push('/queue/${next.id}'),
        ),
      const SizedBox(height: 20),
      const QeSectionTitle('Quick Actions'),
      _QuickActions(waiting: waiting, onViewQueue: () => _openQueue(QueueFilter.active)),
      if (queue != null) ...[
        const SizedBox(height: 20),
        RecentActivityCard(entries: queue, onViewAll: () => _openQueue(QueueFilter.all)),
      ],
    ]);
  }

  Widget _errorView(Object e) {
    final raw = e.toString();
    final isNetwork = raw.contains('connection') || raw.contains('SocketException') || raw.contains('connect');

    scheduleRetry(() => ref.invalidate(dashboardProvider));

    return QeEmptyCard(
      icon: isNetwork ? LucideIcons.wifiOff : LucideIcons.triangleAlert,
      title: isNetwork ? 'Could not reach the server' : 'Something went wrong',
      message: isNetwork
          ? 'Make sure you are on the same WiFi network. Retrying automatically...'
          : 'Retrying automatically...',
      actions: [
        QeButton(
          label: 'Retry Now',
          variant: QeVariant.secondary,
          size: QeSize.sm,
          icon: LucideIcons.rotateCcw,
          onPressed: () {
            cancelRetry();
            ref.invalidate(dashboardProvider);
          },
        ),
      ],
    );
  }
}

// ── KPI block ────────────────────────────────────────────────────────────────

/// Copper "Currently Waiting" card with Avg. Wait, then the Called and Seated cards.
/// Each opens the Queue tab filtered to that status.
class _KpiBlock extends StatelessWidget {
  const _KpiBlock({required this.stats, required this.onOpen});

  final DashboardStats stats;
  final ValueChanged<QueueFilter> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Semantics(
        button: true,
        label: 'Currently waiting: ${stats.waiting + stats.next}',
        child: QePressable(
          scale: 0.98,
          onTap: () => onOpen(QueueFilter.waiting),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.brown,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              boxShadow: const [BoxShadow(offset: Offset(0, 12), blurRadius: 28, spreadRadius: -10, color: Color(0x5C1B1310))],
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(LucideIcons.clock, size: 14, color: AppTheme.amber),
                    const SizedBox(width: 6),
                    Text('CURRENTLY WAITING',
                        style: AppTheme.sans(11,
                            weight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.8), letterSpacing: 0.55)),
                  ]),
                  const SizedBox(height: 6),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    QeAnimatedNumber(
                      value: stats.waiting + stats.next,
                      style: AppTheme.mono(34, weight: FontWeight.w800, color: Colors.white).copyWith(height: 1),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text('guests in line',
                          style: AppTheme.sans(12, weight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.85))),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: AppTheme.darkSurface, borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Avg. Wait',
                      style: AppTheme.sans(10, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.7))),
                  QeAnimatedNumber(
                    value: stats.averageMinutesPerParty,
                    suffix: 'm',
                    style: AppTheme.mono(18, weight: FontWeight.w800, color: AppTheme.amber),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: _SmallKpi(
            label: 'Called',
            value: stats.called,
            icon: LucideIcons.phoneCall,
            bg: AppTheme.blueBg,
            fg: AppTheme.blue,
            onTap: () => onOpen(QueueFilter.called),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SmallKpi(
            label: 'Seated',
            value: stats.seated,
            icon: LucideIcons.armchair,
            bg: AppTheme.greenBg,
            fg: AppTheme.green,
            onTap: () => onOpen(QueueFilter.seated),
          ),
        ),
      ]),
    ]);
  }
}

class _SmallKpi extends StatelessWidget {
  const _SmallKpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: QePressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.card(shadow: const [
            BoxShadow(offset: Offset(0, 6), blurRadius: 18, spreadRadius: -8, color: Color(0x141B1310)),
          ]),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                QeAnimatedNumber(
                  value: value,
                  style: AppTheme.mono(26, weight: FontWeight.w800, color: AppTheme.ink).copyWith(height: 1),
                ),
                const SizedBox(height: 4),
                Text(label, style: AppTheme.sans(12.5, weight: FontWeight.w700, color: AppTheme.ink)),
              ]),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: fg),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Quick actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.waiting, required this.onViewQueue});

  final int waiting;
  final VoidCallback onViewQueue;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _QuickTile('Add Customer', 'Walk-in guest', LucideIcons.userPlus, AppTheme.accentSoft, AppTheme.brown,
          () => context.push('/queue/add')),
      _QuickTile('View Queue', '$waiting waiting', LucideIcons.clipboardList, AppTheme.blueBg, AppTheme.blue, onViewQueue),
      _QuickTile('View History', 'Past records', LucideIcons.history, AppTheme.greenBg, AppTheme.green,
          () => context.push('/queue/history')),
      _QuickTile('Share QR Code', 'Self check-in', LucideIcons.qrCode, AppTheme.sand, AppTheme.ink,
          () => context.go('/qr-code')),
    ];
    return Column(children: [
      for (var row = 0; row < 2; row++) ...[
        if (row > 0) const SizedBox(height: 10),
        Row(children: [
          Expanded(child: tiles[row * 2]),
          const SizedBox(width: 10),
          Expanded(child: tiles[row * 2 + 1]),
        ]),
      ],
    ]);
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile(this.label, this.sub, this.icon, this.bg, this.fg, this.onTap);

  final String label;
  final String sub;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: QePressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.card(),
          child: Row(children: [
            QeIconTile(icon: icon, bg: bg, fg: fg, size: 40, iconSize: 19),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.sans(13.5, weight: FontWeight.w700, color: AppTheme.ink)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.sans(11, color: AppTheme.muted)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
