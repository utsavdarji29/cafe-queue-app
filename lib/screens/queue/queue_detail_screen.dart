import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../models/queue_entry.dart';
import '../widgets/queue_wait_labels.dart';
import 'widgets/edit_customer_sheet.dart';
import '../../providers/queue_provider.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';
import 'widgets/queue_detail_skeleton.dart';

class QueueDetailScreen extends ConsumerStatefulWidget {
  final int entryId;
  const QueueDetailScreen({super.key, required this.entryId});

  @override
  ConsumerState<QueueDetailScreen> createState() => _QueueDetailScreenState();
}

class _QueueDetailScreenState extends ConsumerState<QueueDetailScreen> {
  late Future<QueueEntry> _entryFuture;
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    _entryFuture = ref.read(apiServiceProvider).getEntry(widget.entryId);
  }

  Future<void> _doAction(Future<QueueEntry> Function() action) async {
    setState(() => _actionLoading = true);
    try {
      final entry = await action();
      if (!mounted) return;
      setState(() {
        _entryFuture = Future.value(entry);
        _actionLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionLoading = false);
      AppSnackBar.error(context, 'Action failed. Please try again.');
    }
  }

  Future<void> _confirmAction({
    required String title,
    required String message,
    required VoidCallback onConfirm,
    Color color = AppTheme.brown,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(title),
          ),
        ],
      ),
    );
    if (confirmed == true) onConfirm();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Queue Entry')),
      body: FutureBuilder<QueueEntry>(
        future: _entryFuture,
        builder: (context, snap) {
          if (!snap.hasData && !snap.hasError) {
            return const QueueDetailSkeleton();
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          // During an action the entry stays visible; a thin bar shows progress and taps are blocked.
          return Stack(
            children: [
              AbsorbPointer(absorbing: _actionLoading, child: _body(snap.data!)),
              if (_actionLoading)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 3, semanticsLabel: 'Updating queue'),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _body(QueueEntry entry) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _headerCard(entry),
        const SizedBox(height: 14),
        // A mistaken Call, Skip, Cancel or No-show can be undone right here, at the top.
        if (entry.canUndoCall || entry.canRestore) ...[
          _mistakeUndoCard(entry),
          const SizedBox(height: 14),
        ],
        _detailsCard(entry),
        const SizedBox(height: 24),
        if (entry.isActive) _actionButtons(entry),
        const SizedBox(height: 20),
      ],
    );
  }

  // ── Rich brown header banner ───────────────────────────────────────────────

  Widget _headerCard(QueueEntry entry) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.brown,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brown.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      // Status sits in the top-right corner, so the card is only as tall as the token badge.
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Queue number badge
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            '#${entry.queueNumber}',
            style: AppTheme.mono(24, weight: FontWeight.w800, color: Colors.white),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          // Top padding centres the name and phone against the 68 px token badge.
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                entry.displayName,
                style: AppTheme.serif(21, weight: FontWeight.w700, color: Colors.white, height: 1.1),
              ),
              const SizedBox(height: 4),
              // Tap the number or the call icon to open the phone dialler with it.
              InkWell(
                onTap: () => _openDialler(entry.phone),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.call, size: 14, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.phone,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.70), fontSize: 13),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        StatusChip(status: entry.status, onDark: true),
      ]),
    );
  }

  // ── Details card with section label + dividers ────────────────────────────

  Widget _detailsCard(QueueEntry entry) {
    final rows = <Widget>[
      _infoRow(Icons.people_outline, 'Party size',
          '${entry.partySize} ${entry.partySize == 1 ? "person" : "people"}'),
      // Same "ahead" and wait range the customer sees on their tracking page.
      if (entry.isActive) ...[
        if (entry.groupsAhead != null)
          _infoRow(Icons.person_outline, 'Ahead', QueueWaitLabels.buildGroupsAhead(entry.groupsAhead!)),
        if (QueueWaitLabels.buildWaitRange(entry) != null)
          _infoRow(Icons.schedule_outlined, 'Est. wait', QueueWaitLabels.buildWaitRange(entry)!),
        if (entry.etaSlower)
          _infoRow(Icons.hourglass_bottom_outlined, 'Tables', 'Freeing slower than usual'),
      ],
      _infoRow(Icons.login_outlined, 'Source',
          entry.source == 'qr' ? 'QR Scan' : 'Staff Added'),
      _infoRow(Icons.access_time_outlined, 'Joined at', _formatTime(entry.createdAt)),
      if (entry.calledAt != null)
        _infoRow(Icons.campaign_outlined, 'Called at', _formatTime(entry.calledAt!)),
      if (entry.seatedAt != null)
        _infoRow(Icons.chair_outlined, 'Seated at', _formatTime(entry.seatedAt!)),
      if (entry.cancelledAt != null)
        _infoRow(Icons.cancel_outlined, 'Cancelled at', _formatTime(entry.cancelledAt!)),
      if (entry.noShowAt != null)
        _infoRow(Icons.person_off_outlined, 'No-show at', _formatTime(entry.noShowAt!)),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAD9C4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'GUEST DETAILS',
              style: AppTheme.serif(
                11,
                weight: FontWeight.w700,
                color: AppTheme.brown,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEAD9C4)),
          ...List.generate(rows.length, (i) => Column(
            children: [
              rows[i],
              if (i < rows.length - 1)
                const Divider(height: 1, indent: 60, endIndent: 16, color: Color(0xFFF4E7D8)),
            ],
          )),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppTheme.brownLite,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: AppTheme.brown),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.brownDark.withValues(alpha: 0.48),
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: AppTheme.mono(13, weight: FontWeight.w600, color: AppTheme.brownDark),
        ),
      ]),
    );
  }

  // ── Undo a mistake ─────────────────────────────────────────────────────────

  /// What just happened to the guest, in the owner's words.
  String _mistakeTitle(QueueEntry entry) => switch (entry.status) {
        'called' => '#${entry.queueNumber} was called',
        'skipped' => '#${entry.queueNumber} was skipped',
        'cancelled' => '#${entry.queueNumber} was cancelled',
        'no_show' => '#${entry.queueNumber} was marked no-show',
        _ => '#${entry.queueNumber}',
      };

  /// Clear card at the top: "Was this a mistake? Undo" brings the guest back to the same place.
  Widget _mistakeUndoCard(QueueEntry entry) {
    final notifier = ref.read(queueProvider.notifier);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF0DF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.amber.withValues(alpha: 0.55)),
      ),
      child: Row(children: [
        const Icon(Icons.undo_rounded, color: AppTheme.amber, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_mistakeTitle(entry), style: AppTheme.sans(14, weight: FontWeight.w700, color: AppTheme.brownDark)),
            const SizedBox(height: 2),
            Text(
              'Was this a mistake? Undo puts them back in the same place.',
              style: AppTheme.sans(12, color: AppTheme.brownDark.withValues(alpha: 0.65)),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () => _undoMistake(
            () => entry.canUndoCall ? notifier.undoCall(entry.id) : notifier.restore(entry.id),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.brown,
            minimumSize: const Size(76, 42),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: const Text('Undo'),
        ),
      ]),
    );
  }

  /// Opens the edit sheet and shows the saved details.
  Future<void> _editDetails(QueueEntry entry) async {
    final updated = await showEditCustomerSheet(context, entry);
    if (updated == null || !mounted) return;
    // A block body: an arrow returning the Future makes setState throw before the screen redraws.
    setState(() {
      _entryFuture = Future.value(updated);
    });
    AppSnackBar.success(context, 'Details saved for #${updated.queueNumber}.');
  }

  /// Runs the undo; if someone already changed the guest, shows the latest state instead of an error.
  Future<void> _undoMistake(Future<QueueEntry> Function() undo) async {
    setState(() => _actionLoading = true);
    try {
      final entry = await undo();
      if (!mounted) return;
      setState(() {
        _entryFuture = Future.value(entry);
        _actionLoading = false;
      });
      AppSnackBar.success(context, 'Done. #${entry.queueNumber} is back in the queue.');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entryFuture = ref.read(apiServiceProvider).getEntry(widget.entryId);
        _actionLoading = false;
      });
      AppSnackBar.info(context, 'This guest was already updated.');
    }
  }

  // ── Action buttons ─────────────────────────────────────────────────────────

  Widget _actionButtons(QueueEntry entry) {
    final notifier = ref.read(queueProvider.notifier);
    final items = <Widget>[];

    if (entry.canEdit) {
      items.add(_outlineBtn(
        label: 'Edit Details',
        onPressed: () => _editDetails(entry),
      ));
    }

    if (entry.status == 'waiting' || entry.status == 'next') {
      items.add(_outlineBtn(
        label: 'Call Customer',
        onPressed: () => _doAction(() async => (await notifier.call(entry.id)).entry),
      ));
    }

    if (entry.status == 'called') {
      items.add(_solidBtn(
        label: 'Mark as Seated',
        color: AppTheme.success,
        onPressed: () => _doAction(() => notifier.seat(entry.id)),
      ));
      items.add(_solidBtn(
        label: 'No Show',
        color: Colors.orange,
        onPressed: () => _confirmAction(
          title: 'No Show',
          message: 'Mark ${entry.displayName} as no-show?',
          color: Colors.orange,
          onConfirm: () => _doAction(() async => (await notifier.noShow(entry.id)).entry),
        ),
      ));
    }

    if (entry.status != 'called') {
      items.add(_outlineBtn(
        label: 'Skip',
        onPressed: () => _confirmAction(
          title: 'Skip',
          message: 'Skip ${entry.displayName}?',
          onConfirm: () => _doAction(() => notifier.skip(entry.id)),
        ),
      ));
    }

    items.add(_outlineBtn(
      label: 'Cancel Entry',
      color: AppTheme.error,
      onPressed: () => _confirmAction(
        title: 'Cancel',
        message: "Cancel ${entry.displayName}'s entry?",
        color: AppTheme.error,
        // The screen stays open so the "Undo" card is visible if this was a mistake.
        onConfirm: () => _doAction(() async => (await notifier.cancel(entry.id)).entry),
      ),
    ));

    return Column(
      children: items
          .expand((w) => [w, const SizedBox(height: 10)])
          .toList()
        ..removeLast(),
    );
  }

  Widget _solidBtn({
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: color != null
            ? ElevatedButton.styleFrom(backgroundColor: color)
            : null,
        child: Text(label),
      ),
    );
  }

  Widget _outlineBtn({
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    final c = color ?? AppTheme.brown;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(side: BorderSide(color: c)),
        child: Text(label, style: TextStyle(color: c)),
      ),
    );
  }

  /// Opens the phone dialler with the guest's number filled in (staff still tap Call themselves).
  Future<void> _openDialler(String phone) async {
    final number = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final opened = number.isNotEmpty && await launchUrl(Uri(scheme: 'tel', path: number));
    if (!opened && mounted) {
      AppSnackBar.error(context, 'Could not open the phone app on this device.');
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final a = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $a';
  }
}
