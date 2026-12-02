import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../models/queue_action_result.dart';
import '../../models/queue_entry.dart';
import '../widgets/queue_wait_labels.dart';
import '../widgets/undo_snack_bar.dart';
import '../../providers/queue_provider.dart';
import '../widgets/shared.dart';
import 'widgets/queue_list_skeleton.dart';

class TodayQueueScreen extends ConsumerStatefulWidget {
  const TodayQueueScreen({super.key});

  @override
  ConsumerState<TodayQueueScreen> createState() => _TodayQueueScreenState();
}

class _TodayQueueScreenState extends ConsumerState<TodayQueueScreen> with WidgetsBindingObserver {
  String _filter = 'active';
  String _search = '';
  final _searchCtrl = TextEditingController();
  Timer? _pollTimer;
  Timer? _retryTimer;

  static const _filters = [
    ('active',    'Active'),
    ('all',       'All'),
    ('waiting',   'Waiting'),
    ('next',      'Next'),
    ('called',    'Called'),
    ('seated',    'Seated'),
    ('cancelled', 'Cancelled'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The list is kept between tabs, so fetch a fresh one as soon as the tab opens.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshNow());
    _startPolling();
  }

  /// Stops checking while the app is in the background and catches up the moment it is back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshNow();
      _startPolling();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pollTimer?.cancel();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(liveRefreshInterval, (_) => _refreshNow());
  }

  void _refreshNow() {
    if (mounted && ref.read(queueProvider).hasValue) {
      ref.read(queueProvider.notifier).silentRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _retryTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) ref.read(queueProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(queueProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's Queue"),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'Queue History',
            onPressed: () => context.push('/queue/history'),
          ),
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () => context.push('/queue/add'),
          ),
        ],
      ),
      body: Column(
        children: [
          _filterBar(),
          _searchBar(),
          Expanded(child: queueAsync.when(
            loading: () => const QueueListSkeleton(label: 'Loading queue'),
            error:   (e, _) => _errorView(e),
            data:    (entries) => _list(entries),
          )),
        ],
      ),
      bottomNavigationBar: BottomNav(currentIndex: 1),
    );
  }

  Widget _errorView(Object e) {
    _scheduleRetry();
    final bool isNetwork = e.toString().contains('SocketException') ||
        e.toString().contains('connection') ||
        e.toString().contains('connect');
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(isNetwork ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
          size: 48, color: Colors.grey),
      const SizedBox(height: 12),
      Text(
        isNetwork
            ? 'No connection to server.\nRetrying automatically...'
            : 'Something went wrong.\nRetrying automatically...',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey),
      ),
      const SizedBox(height: 16),
      TextButton(
        onPressed: () {
          _retryTimer?.cancel();
          ref.read(queueProvider.notifier).refresh();
        },
        child: const Text('Retry Now'),
      ),
    ]));
  }

  Widget _filterBar() {
    return Container(
      height: 54,
      color: Colors.white,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        children: _filters.map((f) {
          final selected = _filter == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(f.$2),
              selected: selected,
              showCheckmark: false,
              backgroundColor: Colors.white,
              selectedColor: AppTheme.brown,
              side: BorderSide(
                color: selected ? AppTheme.brown : const Color(0xFFEAD9C4),
                width: selected ? 1.5 : 1.0,
              ),
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppTheme.brownDark.withValues(alpha: 0.55),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
              onSelected: (_) => setState(() => _filter = f.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _search = v),
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search by name or phone...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.brown),
          suffixIcon: _search.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16, color: Colors.grey),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _search = '');
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          filled: true,
          fillColor: AppTheme.creamShade,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _list(List<QueueEntry> entries) {
    var filtered = switch (_filter) {
      'all'    => entries,
      'active' => entries.where((e) => e.isActive).toList(),
      _        => entries.where((e) => e.status == _filter).toList(),
    };

    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      filtered = filtered.where((e) =>
        e.phone.contains(q) ||
        (e.customerName?.toLowerCase().contains(q) ?? false),
      ).toList();
    }

    if (filtered.isEmpty) {
      return RefreshIndicator(
        color: AppTheme.brown,
        onRefresh: () => ref.read(queueProvider.notifier).refresh(),
        child: ListView(children: const [
          SizedBox(height: 120),
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
            SizedBox(height: 12),
            Text('No entries', style: TextStyle(color: Colors.grey)),
          ])),
        ]),
      );
    }

    return RefreshIndicator(
      color: AppTheme.brown,
      onRefresh: () => ref.read(queueProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: filtered.length,
        itemBuilder: (_, i) => _QueueCard(entry: filtered[i]),
      ),
    );
  }
}

// ── Queue Card ────────────────────────────────────────────────────────────────

class _QueueCard extends ConsumerStatefulWidget {
  final QueueEntry entry;
  const _QueueCard({required this.entry});

  @override
  ConsumerState<_QueueCard> createState() => _QueueCardState();
}

class _QueueCardState extends ConsumerState<_QueueCard> {
  bool _loading = false;

  /// Runs an owner action; with [undoMessage] and [undo] it then offers UNDO for a mistaken tap.
  /// Call, Cancel and No-show answer with the undo window: the bar stays that long and counts down
  /// to the guest's message, which the server holds until then.
  Future<void> _run(
    Future<Object> Function() action, {
    String? undoMessage,
    Future<QueueEntry> Function()? undo,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      final result = await action();
      if (undoMessage != null && undo != null) {
        final window = result is QueueActionResult ? result : null;
        UndoSnackBar.show(
          messenger,
          message: undoMessage,
          onUndo: () => undo(),
          visibleFor: window?.undoWindow,
          messageHoldSeconds: window?.messageHoldSeconds,
        );
      }
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Failed to refresh queue. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirm({
    required String title,
    required String message,
    required VoidCallback onConfirm,
    required Color color,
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

  Color _accentColor(String status) => switch (status) {
    'waiting' => const Color(0xFFD08A3F),
    'next'    => const Color(0xFFD08A3F),
    'called'  => AppTheme.success,
    'seated'  => const Color(0xFF1565C0),
    _         => const Color(0xFFCDBBAA),
  };

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final notifier = ref.read(queueProvider.notifier);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAD9C4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(children: [
            // Left status stripe
            Container(width: 4, color: _accentColor(entry.status)),
            Expanded(
              child: InkWell(
                onTap: () => context.push('/queue/${entry.id}'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: number + name/details + status chip + chevron. The chip and chevron sit
                      // together on the right, both centred on the row, so they always line up.
                      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        _QueueNumber(number: entry.queueNumber, isActive: entry.isActive),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            entry.displayName,
                            style: AppTheme.serif(15, weight: FontWeight.w700, color: AppTheme.brownDark),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Row(children: [
                            const Icon(Icons.people_outline, size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              '${entry.partySize} ${entry.partySize == 1 ? "person" : "people"}',
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                            if (entry.isActive && QueueWaitLabels.buildWaitRange(entry) != null) ...[
                              const SizedBox(width: 10),
                              const Icon(Icons.schedule_outlined, size: 13, color: Colors.grey),
                              const SizedBox(width: 3),
                              Text(
                                QueueWaitLabels.buildWaitRange(entry)!,
                                style: AppTheme.mono(11, weight: FontWeight.w600, color: AppTheme.brown),
                              ),
                            ],
                          ]),
                        ])),
                        const SizedBox(width: 8),
                        StatusChip(status: entry.status),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                      ]),
                      // Inline action buttons
                      if (_showActions(entry)) ...[
                        const SizedBox(height: 12),
                        Container(height: 1, color: const Color(0xFFF4E7D8)),
                        const SizedBox(height: 10),
                        _actions(entry, notifier),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  bool _showActions(QueueEntry entry) =>
      entry.status == 'waiting' || entry.status == 'next' || entry.status == 'called';

  Widget _actions(QueueEntry entry, QueueNotifier notifier) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Center(child: BrandedLoader(size: 26)),
      );
    }

    if (entry.status == 'waiting' || entry.status == 'next') {
      final isFront = entry.position == 1;
      void onCall() => _confirm(
        title: 'Call Customer',
        message: 'Call ${entry.displayName} (#${entry.queueNumber}) to the counter?',
        color: AppTheme.brown,
        onConfirm: () => _run(
          () => notifier.call(entry.id),
          undoMessage: '#${entry.queueNumber} called',
          undo: () => notifier.undoCall(entry.id),
        ),
      );

      return SizedBox(
        width: double.infinity,
        height: 40,
        child: isFront
            ? ElevatedButton.icon(
                onPressed: onCall,
                icon: const Icon(Icons.campaign_outlined, size: 16),
                label: const Text('Call Customer'),
              )
            : OutlinedButton.icon(
                onPressed: onCall,
                icon: const Icon(Icons.campaign_outlined, size: 16, color: AppTheme.brown),
                label: const Text('Call Customer', style: TextStyle(color: AppTheme.brown)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.brown)),
              ),
      );
    }

    // status == 'called' — three actions in a row
    return Row(children: [
      Expanded(child: SizedBox(
        height: 40,
        child: ElevatedButton.icon(
          onPressed: () => _confirm(
            title: 'Mark as Seated',
            message: 'Seat ${entry.displayName} (#${entry.queueNumber})?',
            color: AppTheme.success,
            onConfirm: () => _run(() => notifier.seat(entry.id)),
          ),
          icon: const Icon(Icons.chair_outlined, size: 15),
          label: const Text('Seat'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.success,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
        ),
      )),
      const SizedBox(width: 7),
      Expanded(child: SizedBox(
        height: 40,
        child: OutlinedButton.icon(
          onPressed: () => _confirm(
            title: 'No Show',
            message: 'Mark ${entry.displayName} as no-show?',
            color: Colors.orange,
            onConfirm: () => _run(
              () => notifier.noShow(entry.id),
              undoMessage: '#${entry.queueNumber} marked no-show',
              undo: () => notifier.restore(entry.id),
            ),
          ),
          icon: const Icon(Icons.person_off_outlined, size: 15, color: Colors.orange),
          label: const Text('No-show', style: TextStyle(color: Colors.orange)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.orange),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
        ),
      )),
      const SizedBox(width: 7),
      Expanded(child: SizedBox(
        height: 40,
        child: OutlinedButton.icon(
          onPressed: () => _confirm(
            title: 'Cancel',
            message: "Cancel ${entry.displayName}'s entry?",
            color: AppTheme.error,
            onConfirm: () => _run(
              () => notifier.cancel(entry.id),
              undoMessage: '#${entry.queueNumber} cancelled',
              undo: () => notifier.restore(entry.id),
            ),
          ),
          icon: const Icon(Icons.cancel_outlined, size: 15, color: AppTheme.error),
          label: const Text('Cancel', style: TextStyle(color: AppTheme.error)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppTheme.error),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
        ),
      )),
    ]);
  }
}

// ── Queue Number Badge ────────────────────────────────────────────────────────

class _QueueNumber extends StatelessWidget {
  final int number;
  final bool isActive;
  const _QueueNumber({required this.number, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: isActive ? AppTheme.brown : AppTheme.creamShade,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isActive
            ? [BoxShadow(
                color: AppTheme.brown.withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        '#$number',
        style: AppTheme.mono(
          13,
          weight: FontWeight.w800,
          color: isActive ? Colors.white : AppTheme.brown,
        ),
      ),
    );
  }
}
