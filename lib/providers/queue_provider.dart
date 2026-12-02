import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/dashboard_stats.dart';
import '../models/queue_action_result.dart';
import '../models/queue_entry.dart';
import 'providers.dart';

class QueueNotifier extends AsyncNotifier<List<QueueEntry>> {
  @override
  Future<List<QueueEntry>> build() => _fetch();

  Future<List<QueueEntry>> _fetch() =>
      ref.read(apiServiceProvider).getTodayQueue();

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }

  /// Refreshes the list in the background without showing a loading spinner —
  /// used for periodic polling so the screen doesn't flicker every few seconds.
  /// Errors are swallowed so a brief network hiccup keeps the existing list visible.
  Future<void> silentRefresh() async {
    try {
      final entries = await _fetch();
      state = AsyncValue.data(entries);
    } catch (_) {
      // keep showing the last known list
    }
  }

  void _refreshDashboard() => ref.invalidate(dashboardProvider);

  Future<QueueActionResult> call(int id) async {
    final result = await ref.read(apiServiceProvider).callCustomer(id);
    await refresh();
    _refreshDashboard();
    return result;
  }

  Future<QueueEntry> seat(int id) async {
    final entry = await ref.read(apiServiceProvider).seatCustomer(id);
    await refresh();
    _refreshDashboard();
    return entry;
  }

  Future<QueueEntry> skip(int id) async {
    final entry = await ref.read(apiServiceProvider).skipCustomer(id);
    await refresh();
    _refreshDashboard();
    return entry;
  }

  Future<QueueActionResult> cancel(int id) async {
    final result = await ref.read(apiServiceProvider).cancelCustomer(id);
    await refresh();
    _refreshDashboard();
    return result;
  }

  Future<QueueActionResult> noShow(int id) async {
    final result = await ref.read(apiServiceProvider).noShowCustomer(id);
    await refresh();
    _refreshDashboard();
    return result;
  }

  Future<QueueEntry> updateCustomer(int id, {required String phone, required int partySize, String? customerName}) async {
    final entry = await ref.read(apiServiceProvider).updateCustomer(id, phone: phone, partySize: partySize, customerName: customerName);
    await refresh();
    _refreshDashboard(); // the Next Up card shows the name and party size
    return entry;
  }

  Future<QueueEntry> undoCall(int id) async {
    final entry = await ref.read(apiServiceProvider).undoCall(id);
    await refresh();
    _refreshDashboard();
    return entry;
  }

  Future<QueueEntry> restore(int id) async {
    final entry = await ref.read(apiServiceProvider).restoreCustomer(id);
    await refresh();
    _refreshDashboard();
    return entry;
  }
}

final queueProvider = AsyncNotifierProvider<QueueNotifier, List<QueueEntry>>(QueueNotifier.new);

/// How often the Dashboard and Queue tabs re-check the server while they are on screen, so guests
/// who join, leave or are changed from another phone or the QR page show up without a manual refresh.
const Duration liveRefreshInterval = Duration(seconds: 5);

class DashboardNotifier extends AsyncNotifier<DashboardStats> {
  @override
  Future<DashboardStats> build() => ref.watch(apiServiceProvider).getDashboard();

  /// Reloads in the background without a loading state; a brief network hiccup keeps the last numbers.
  Future<void> silentRefresh() async {
    try {
      final stats = await ref.read(apiServiceProvider).getDashboard();
      state = AsyncValue.data(stats);
    } catch (_) {
      // keep showing the last known numbers
    }
  }
}

final dashboardProvider = AsyncNotifierProvider<DashboardNotifier, DashboardStats>(DashboardNotifier.new);

final settingsProvider = FutureProvider.autoDispose((ref) {
  return ref.watch(apiServiceProvider).getSettings();
});

final profileProvider = FutureProvider((ref) {
  return ref.watch(apiServiceProvider).getProfile();
});

final qrCodeProvider = FutureProvider.autoDispose((ref) {
  return ref.watch(apiServiceProvider).getQrCode();
});

/// Loads queue history for a given date (YYYY-MM-DD).
final historyProvider = FutureProvider.autoDispose
    .family<List<QueueEntry>, String>((ref, date) {
  return ref.watch(apiServiceProvider).getQueueHistory(date: date);
});
