import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import '../../models/dashboard_stats.dart';
import 'widgets/dashboard_skeleton.dart';
import '../../providers/owner_notifications_provider.dart';
import '../../models/queue_entry.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../config/app_config.dart';
import '../widgets/shared.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _retryTimer;

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) ref.invalidate(dashboardProvider);
    });
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final dashAsync  = ref.watch(dashboardProvider);
    final cafeName   = ref.watch(authProvider).valueOrNull?.cafeName ?? 'Dashboard';
    final logoUrl    = ref.watch(profileProvider).valueOrNull?.logoUrl;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.cream,
        body: RefreshIndicator(
          color: AppTheme.brown,
          displacement: 90,
          onRefresh: () {
            ref.invalidate(ownerUnreadCountProvider);
            return ref.refresh(dashboardProvider.future);
          },
          child: dashAsync.when(
            // The hero is known before the stats arrive, so only the stats show a skeleton.
            loading: () => _body(null, cafeName, logoUrl),
            error: (e, _) => _errorView(e),
            data: (stats) => _body(stats, cafeName, logoUrl),
          ),
        ),
        bottomNavigationBar: BottomNav(currentIndex: 0),
      ),
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────

  Widget _body(DashboardStats? stats, String cafeName, String? logoUrl) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _heroHeader(cafeName),
              Positioned(top: 8, right: 16, child: SafeArea(child: _notificationBell())),
              Positioned(
                bottom: -44,
                right: 20,
                child: _heroCafeAvatar(cafeName, logoUrl),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 62, 16, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate(stats == null ? const [DashboardSkeleton()] : [
              _sectionLabel("Today's Activity"),
              const SizedBox(height: 12),
              _statsGrid(stats),
              const SizedBox(height: 22),
              if (stats.nextCustomer != null) ...[
                _sectionLabel('Next Up'),
                const SizedBox(height: 12),
                _nextUpCard(stats.nextCustomer!),
                const SizedBox(height: 22),
              ],
              _sectionLabel('Quick Actions'),
              const SizedBox(height: 12),
              _quickActions(stats),
            ]),
          ),
        ),
      ],
    );
  }

  // ── Hero header ───────────────────────────────────────────────────────────

  Widget _notificationBell() {
    final count = ref.watch(ownerUnreadCountProvider).valueOrNull ?? 0;
    return IconButton(
      tooltip: count == 0 ? 'Notifications' : 'Notifications ($count unread)',
      onPressed: () {
        ref.invalidate(ownerUnreadCountProvider);
        context.push('/notifications');
      },
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.12),
      ),
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppTheme.amber,
        textColor: AppTheme.brownDark,
        offset: const Offset(6, -6),
        label: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5),
        ),
        child: Icon(
          count > 0 ? Icons.notifications_rounded : Icons.notifications_none_rounded,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _heroHeader(String cafeName) {
    final dateStr = DateFormat('EEEE, d MMMM').format(DateTime.now());

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A2E1A), Color(0xFF6F4E37), Color(0xFF7B5A3E)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Space so greeting clears the fixed profile button overlay
              const SizedBox(height: 8),
              // Greeting in amber
              Text(
                _greeting,
                style: AppTheme.sans(13,
                    color: AppTheme.amber, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              // Cafe name — right padding leaves room for logo avatar
              Padding(
                padding: const EdgeInsets.only(right: 100),
                child: Text(cafeName,
                    style: AppTheme.serif(26, color: Colors.white)),
              ),
              const SizedBox(height: 10),
              // Date + live badge
              Row(children: [
                Icon(Icons.calendar_today_outlined,
                    size: 12, color: Colors.white.withValues(alpha: 0.6)),
                const SizedBox(width: 5),
                Text(dateStr,
                    style: AppTheme.sans(12,
                        color: Colors.white.withValues(alpha: 0.65))),
                const SizedBox(width: 10),
                _liveBadge(),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroCafeAvatar(String cafeName, String? logoUrl) {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brown.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(
        child: logoUrl != null
            ? Image.network(
                logoUrl.startsWith('http')
                    ? logoUrl
                    : '${AppConfig.uploadsBaseUrl}$logoUrl',
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, st) => _avatarInitial(cafeName),
              )
            : _avatarInitial(cafeName),
      ),
    );
  }

  Widget _avatarInitial(String name) {
    return Container(
      color: AppTheme.brownLite,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: AppTheme.serif(32, color: AppTheme.brown),
        ),
      ),
    );
  }


  Widget _liveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: Color(0xFF4CAF50),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text('Live',
            style: AppTheme.sans(10,
                color: Colors.white.withValues(alpha: 0.8),
                weight: FontWeight.w600)),
      ]),
    );
  }

  // ── Next Up card ──────────────────────────────────────────────────────────

  Widget _nextUpCard(QueueEntry entry) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5C3520), Color(0xFF7B5230)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brown.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Label + status
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.arrow_circle_up_rounded,
                    color: Colors.white, size: 13),
                const SizedBox(width: 5),
                Text('NEXT UP',
                    style: AppTheme.sans(11,
                        color: Colors.white, weight: FontWeight.w700)),
              ]),
            ),
            const Spacer(),
            StatusChip(status: entry.status, onDark: true),
          ]),
          const SizedBox(height: 16),
          // Customer row
          Row(children: [
            // Queue number
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22), width: 1.5),
              ),
              child: Center(
                child: Text('#${entry.queueNumber}',
                    style: AppTheme.mono(15,
                        weight: FontWeight.w800, color: Colors.white)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.displayName,
                        style: AppTheme.serif(17, color: Colors.white),
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 5),
                    Row(children: [
                      Icon(Icons.people_outline,
                          size: 13,
                          color: Colors.white.withValues(alpha: 0.65)),
                      const SizedBox(width: 4),
                      Text(
                        '${entry.partySize} ${entry.partySize == 1 ? "person" : "people"}',
                        style: AppTheme.sans(12,
                            color: Colors.white.withValues(alpha: 0.7)),
                      ),
                      if (entry.estimatedWaitMinutes != null &&
                          entry.estimatedWaitMinutes! > 0) ...[
                        Text('  ·  ',
                            style: AppTheme.sans(12,
                                color:
                                    Colors.white.withValues(alpha: 0.4))),
                        Icon(Icons.schedule_outlined,
                            size: 12,
                            color: Colors.white.withValues(alpha: 0.65)),
                        const SizedBox(width: 3),
                        Text('~${entry.estimatedWaitMinutes} min',
                            style: AppTheme.mono(11,
                                weight: FontWeight.w600,
                                color: const Color(0xFFFFD166))),
                      ],
                    ]),
                  ]),
            ),
          ]),
          const SizedBox(height: 16),
          // View button
          GestureDetector(
            onTap: () => context.push('/queue/${entry.id}'),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('View Customer',
                          style: AppTheme.sans(14,
                              color: AppTheme.brown,
                              weight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded,
                          size: 16, color: AppTheme.brown),
                    ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ── Stats grid ────────────────────────────────────────────────────────────

  Widget _statsGrid(DashboardStats stats) {
    return Column(children: [
      Row(children: [
        Expanded(
          child: _statCard('Waiting', stats.waiting,
              Icons.hourglass_empty_rounded,
              const Color(0xFFFF8C42), const Color(0xFFFFF3E8)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard('Next', stats.next,
              Icons.notifications_active_outlined,
              const Color(0xFFFFAB00), const Color(0xFFFFF8E1)),
        ),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: _statCard('Called', stats.called,
              Icons.campaign_outlined,
              AppTheme.success, const Color(0xFFEBF5EB)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard('Seated', stats.seated,
              Icons.chair_outlined,
              const Color(0xFF1565C0), const Color(0xFFE8F0FE)),
        ),
      ]),
    ]);
  }

  Widget _statCard(String label, int value, IconData icon, Color color,
      Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE0D4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Watermark icon
          Positioned(
            bottom: -6,
            right: -4,
            child: Icon(icon, size: 68, color: color.withValues(alpha: 0.07)),
          ),
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$value',
                  style: AppTheme.mono(26, weight: FontWeight.w800, color: color)),
              Text(label,
                  style: AppTheme.sans(11,
                      color: AppTheme.brownDark.withValues(alpha: 0.5),
                      weight: FontWeight.w500)),
            ]),
          ]),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _sectionLabel(String text) {
    return Text(text,
        style: AppTheme.serif(15,
            color: AppTheme.brownDark, weight: FontWeight.w700));
  }

  Widget _quickActions(DashboardStats stats) {
    return Row(children: [
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () => context.push('/queue/add'),
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: const Text('Add Customer'),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () => context.push('/queue'),
          icon: const Icon(Icons.list_alt_outlined, size: 18),
          label: Text('Queue (${stats.totalActive})'),
        ),
      ),
    ]);
  }

  Widget _errorView(Object e) {
    final String raw = e.toString();
    final bool isNetwork = raw.contains('connection') ||
        raw.contains('SocketException') ||
        raw.contains('connect');

    _scheduleRetry();

    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(
            isNetwork
                ? Icons.wifi_off_rounded
                : Icons.error_outline_rounded,
            size: 48,
            color: Colors.grey),
        const SizedBox(height: 12),
        Text(
          isNetwork
              ? 'Could not reach the server.\nMake sure you are on the same WiFi network.'
              : 'Something went wrong.\nRetrying automatically...',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(raw,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () {
            _retryTimer?.cancel();
            ref.invalidate(dashboardProvider);
          },
          child: const Text('Retry Now'),
        ),
      ]),
    );
  }
}
