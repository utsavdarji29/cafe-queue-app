import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../models/queue_entry.dart';
import '../../queue/today_queue_screen.dart' show minutesSince;
import '../../widgets/qe_ui.dart';
import 'dashboard_hero.dart' show PulseDot;

/// Dark "Next Up" card: the guest to serve next with Call Now (waiting) or Seat Guest (called),
/// and View Details.
class NextUpCard extends StatelessWidget {
  const NextUpCard({
    super.key,
    required this.entry,
    required this.busy,
    required this.onAction,
    required this.onDetails,
  });

  final QueueEntry entry;

  /// True while Call / Seat is being saved.
  final bool busy;
  final VoidCallback onAction;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final called = entry.status == 'called';
    final info = AppTheme.sans(12, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.85));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.brownDark,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.darkSurface),
        boxShadow: const [BoxShadow(offset: Offset(0, 14), blurRadius: 32, spreadRadius: -10, color: Color(0x610F172A))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppTheme.darkSurface, borderRadius: BorderRadius.circular(999)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const PulseDot(color: AppTheme.amber),
              const SizedBox(width: 6),
              Text('NEXT CUSTOMER',
                  style: AppTheme.sans(10.5, weight: FontWeight.w800, color: AppTheme.amber, letterSpacing: 0.5)),
            ]),
          ),
          const Spacer(),
          QeStatusBadge(status: entry.status, onDark: true),
        ]),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('#${entry.queueNumber}', style: AppTheme.mono(12.5, weight: FontWeight.w700, color: AppTheme.amber)),
              const SizedBox(height: 2),
              Text(entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.serif(22, color: Colors.white)),
            ]),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(LucideIcons.users, size: 14, color: AppTheme.amber),
              const SizedBox(width: 4),
              Text(guestsLabel(entry.partySize), style: info),
            ]),
            const SizedBox(height: 2),
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(LucideIcons.clock, size: 14, color: AppTheme.amber),
              const SizedBox(width: 4),
              Text('${minutesSince(entry.createdAt)} min',
                  style: info.copyWith(color: Colors.white.withValues(alpha: 0.65))),
            ]),
          ]),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: QeButton(
              label: called ? 'Seat Guest' : 'Call Now',
              variant: QeVariant.caramel,
              size: QeSize.md,
              icon: called ? LucideIcons.armchair : LucideIcons.phoneCall,
              loading: busy,
              fullWidth: true,
              onPressed: onAction,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: QeButton(
              label: 'View Details',
              variant: QeVariant.dark,
              size: QeSize.md,
              iconRight: LucideIcons.arrowRight,
              fullWidth: true,
              onPressed: onDetails,
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Shown instead of Next Up when nobody is waiting or called.
class NextUpEmptyCard extends StatelessWidget {
  const NextUpEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.card(shadow: null),
      child: Column(children: [
        Text('All guests served', style: AppTheme.sans(15, weight: FontWeight.w700, color: AppTheme.ink)),
        const SizedBox(height: 4),
        Text('Tap below to add a walk-in guest.', style: AppTheme.sans(12.5, color: AppTheme.body)),
      ]),
    );
  }
}
