import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import '../../models/queue_entry.dart';
import '../../providers/queue_provider.dart';
import '../widgets/shared.dart';

class QueueHistoryScreen extends ConsumerStatefulWidget {
  const QueueHistoryScreen({super.key});

  @override
  ConsumerState<QueueHistoryScreen> createState() => _QueueHistoryScreenState();
}

class _QueueHistoryScreenState extends ConsumerState<QueueHistoryScreen> {
  DateTime _date = DateTime.now();
  String   _statusFilter = 'all';
  String   _search = '';
  final _searchCtrl = TextEditingController();

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_date);

  bool get _isToday {
    final now = DateTime.now();
    return _date.year == now.year && _date.month == now.month && _date.day == now.day;
  }

  void _prevDay() => setState(() => _date = _date.subtract(const Duration(days: 1)));

  void _nextDay() {
    if (!_isToday) setState(() => _date = _date.add(const Duration(days: 1)));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppTheme.brown,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  List<QueueEntry> _applyFilters(List<QueueEntry> entries) {
    var list = entries;
    if (_statusFilter != 'all') {
      list = list.where((e) => e.status == _statusFilter).toList();
    }
    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((e) =>
        e.phone.contains(q) ||
        (e.customerName?.toLowerCase().contains(q) ?? false),
      ).toList();
    }
    return list;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(historyProvider(_dateKey));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Queue History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          _DateNav(),
          _FilterBar(
            selected: _statusFilter,
            onChanged: (s) => setState(() => _statusFilter = s),
          ),
          _SearchBar(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
          ),
          Expanded(
            child: historyAsync.when(
              loading: () => const BrandedLoadingPanel(
                message: 'Loading history...',
                subtitle: 'Fetching past entries',
              ),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (entries) {
                final filtered = _applyFilters(entries);
                return _HistoryList(
                  entries: filtered,
                  totalForDay: entries.length,
                  onRefresh: () => ref.refresh(historyProvider(_dateKey)),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNav(currentIndex: 1),
    );
  }

  // ignore: non_constant_identifier_names
  Widget _DateNav() {
    final label = _isToday
        ? 'Today'
        : DateFormat('EEE, d MMM yyyy').format(_date);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: AppTheme.brown),
            onPressed: _prevDay,
          ),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.creamShade,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 14, color: AppTheme.brown),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTheme.serif(
                      14,
                      weight: FontWeight.w700,
                      color: AppTheme.brownDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.chevron_right,
              color: _isToday
                  ? Colors.grey.shade300
                  : AppTheme.brown,
            ),
            onPressed: _isToday ? null : _nextDay,
          ),
        ],
      ),
    );
  }
}

// ── Filter bar ────────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _FilterBar({required this.selected, required this.onChanged});

  static const _filters = [
    ('all',       'All'),
    ('seated',    'Seated'),
    ('no_show',   'No-show'),
    ('cancelled', 'Cancelled'),
    ('skipped',   'Skipped'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      color: Colors.white,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        children: _filters.map((f) {
          final isSelected = selected == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(f.$2),
              selected: isSelected,
              showCheckmark: false,
              backgroundColor: Colors.white,
              selectedColor: AppTheme.brown,
              side: BorderSide(
                color: isSelected ? AppTheme.brown : const Color(0xFFDED0C4),
                width: isSelected ? 1.5 : 1.0,
              ),
              labelStyle: TextStyle(
                color: isSelected
                    ? Colors.white
                    : AppTheme.brownDark.withValues(alpha: 0.55),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
              onSelected: (_) => onChanged(f.$1),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search by name or phone...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.brown),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16, color: Colors.grey),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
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
}

// ── History list ──────────────────────────────────────────────────────────────

class _HistoryList extends StatelessWidget {
  final List<QueueEntry> entries;
  final int totalForDay;
  final VoidCallback onRefresh;

  const _HistoryList({
    required this.entries,
    required this.totalForDay,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (totalForDay == 0) {
      return RefreshIndicator(
        color: AppTheme.brown,
        onRefresh: () async => onRefresh(),
        child: ListView(children: const [
          SizedBox(height: 100),
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.history_outlined, size: 52, color: Colors.grey),
            SizedBox(height: 12),
            Text('No history for this day',
                style: TextStyle(color: Colors.grey, fontSize: 15)),
            SizedBox(height: 4),
            Text('Try a different date',
                style: TextStyle(color: Colors.grey, fontSize: 13)),
          ])),
        ]),
      );
    }

    if (entries.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.filter_list_off_outlined, size: 42, color: Colors.grey),
        const SizedBox(height: 12),
        const Text('No matching entries',
            style: TextStyle(color: Colors.grey, fontSize: 15)),
        const SizedBox(height: 4),
        Text('$totalForDay total for this day',
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
      ]));
    }

    return RefreshIndicator(
      color: AppTheme.brown,
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: entries.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${entries.length} ${entries.length == 1 ? "entry" : "entries"}${totalForDay != entries.length ? " (filtered from $totalForDay)" : ""}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            );
          }
          return _HistoryCard(entry: entries[i - 1]);
        },
      ),
    );
  }
}

// ── History card ──────────────────────────────────────────────────────────────

class _HistoryCard extends StatelessWidget {
  final QueueEntry entry;
  const _HistoryCard({required this.entry});

  Color _statusColor(String status) => switch (status) {
    'seated'    => const Color(0xFF1565C0),
    'no_show'   => Colors.orange,
    'cancelled' => AppTheme.error,
    'skipped'   => Colors.grey,
    _           => Colors.grey,
  };

  String? _duration() {
    if (entry.status == 'seated' && entry.seatedAt != null) {
      final mins = entry.seatedAt!.difference(entry.createdAt).inMinutes;
      return 'Waited ${mins}m';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final color    = _statusColor(entry.status);
    final timeStr  = DateFormat('h:mm a').format(entry.createdAt);
    final duration = _duration();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDE0D4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: IntrinsicHeight(
          child: Row(children: [
            Container(width: 4, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Queue number badge
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppTheme.creamShade,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '#${entry.queueNumber}',
                        style: AppTheme.mono(12,
                            weight: FontWeight.w800, color: AppTheme.brown),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Main content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Text(
                                entry.displayName,
                                style: AppTheme.serif(14,
                                    weight: FontWeight.w700,
                                    color: AppTheme.brownDark),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            StatusChip(status: entry.status),
                          ]),
                          const SizedBox(height: 5),
                          Row(children: [
                            const Icon(Icons.people_outline,
                                size: 13, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              '${entry.partySize} ${entry.partySize == 1 ? "person" : "people"}',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.access_time_outlined,
                                size: 13, color: Colors.grey),
                            const SizedBox(width: 3),
                            Text(
                              timeStr,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                            if (duration != null) ...[
                              const SizedBox(width: 10),
                              const Icon(Icons.timer_outlined,
                                  size: 13, color: Color(0xFF1565C0)),
                              const SizedBox(width: 3),
                              Text(
                                duration,
                                style: const TextStyle(
                                  color: Color(0xFF1565C0),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ]),
                          if (entry.source == 'qr') ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.amber.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.qr_code,
                                    size: 11, color: AppTheme.amber),
                                const SizedBox(width: 3),
                                Text(
                                  'Joined via QR',
                                  style: TextStyle(
                                    color: AppTheme.amber,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
