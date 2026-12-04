import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../models/queue_entry.dart';
import '../../widgets/qe_ui.dart';

/// One thing that happened in today's queue, read from the guest's timestamps.
class _Activity {
  const _Activity(this.entry, this.at, this.message, this.icon, this.bg, this.fg);

  final QueueEntry entry;
  final DateTime at;
  final String message;
  final IconData icon;
  final Color bg;
  final Color fg;
}

/// "Recent Activity": the latest 4 events of today's queue (joined, called, seated, cancelled,
/// no-show), built from the entries' timestamps; a tap opens that guest.
class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard({super.key, required this.entries, required this.onViewAll});

  static const int _maxItems = 4;

  final List<QueueEntry> entries;
  final VoidCallback onViewAll;

  static List<_Activity> _latest(List<QueueEntry> entries) {
    final events = <_Activity>[
      for (final e in entries) ...[
        _Activity(e, e.createdAt, '${e.displayName} added to queue', LucideIcons.userPlus, AppTheme.accentSoft, AppTheme.brown),
        if (e.calledAt != null)
          _Activity(e, e.calledAt!, '${e.displayName} has been called', LucideIcons.phoneCall, AppTheme.blueBg, AppTheme.blue),
        if (e.seatedAt != null)
          _Activity(e, e.seatedAt!, '${e.displayName} has been seated', LucideIcons.armchair, AppTheme.greenBg, AppTheme.green),
        if (e.cancelledAt != null)
          _Activity(e, e.cancelledAt!, "${e.displayName}'s spot was cancelled", LucideIcons.clock, AppTheme.redBg, AppTheme.red),
        if (e.noShowAt != null)
          _Activity(e, e.noShowAt!, '${e.displayName} marked as no-show', LucideIcons.clock, AppTheme.redBg, AppTheme.red),
      ],
    ]..sort((a, b) => b.at.compareTo(a.at));
    return events.take(_maxItems).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _latest(entries);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      QeSectionTitle(
        'Recent Activity',
        trailing: GestureDetector(
          onTap: onViewAll,
          child: Text('View All', style: AppTheme.sans(12.5, weight: FontWeight.w700, color: AppTheme.brown)),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.card(shadow: const [
          BoxShadow(offset: Offset(0, 4), blurRadius: 16, spreadRadius: -8, color: Color(0x0F0F172A)),
        ]),
        child: items.isEmpty
            ? Text('No activity yet today.', style: AppTheme.sans(12.5, color: AppTheme.body))
            : Column(children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _ActivityRow(activity: items[i], last: i == items.length - 1),
                ],
              ]),
      ),
    ]);
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity, required this.last});

  final _Activity activity;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final a = activity;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/queue/${a.entry.id}'),
        child: Stack(clipBehavior: Clip.none, children: [
          // Thin line joining this icon to the next one.
          if (!last)
            Positioned(
              left: 15.5,
              top: 36,
              child: Container(width: 1, height: 16, color: AppTheme.border),
            ),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            QeIconTile(icon: a.icon, bg: a.bg, fg: a.fg, size: 32, iconSize: 15),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.sans(13, weight: FontWeight.w600, color: AppTheme.ink)),
                const SizedBox(height: 2),
                Text(DateFormat('h:mm a').format(a.at), style: AppTheme.sans(11, color: AppTheme.muted)),
              ]),
            ),
          ]),
        ]),
      ),
    );
  }
}
