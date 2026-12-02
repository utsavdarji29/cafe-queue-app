import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/dashboard_stats.dart';
import '../models/queue_action_result.dart';
import '../models/queue_entry.dart';
import 'providers.dart';

/// Loads in the background for a provider that polls: one request at a time, newest answer wins.
///
/// - A poll that fires while a request is still running joins it instead of sending another one.
/// - [reload] always sends a fresh request (after a change) and drops any older answer still on its
///   way, so a slow poll can never bring back the list from before the change.
/// - An answer equal to what is on screen is not applied, so nothing redraws when nothing changed.
mixin _BackgroundLoad<T> on AsyncNotifier<T> {
  int _generation = 0;
  Future<void>? _inFlight;

  Future<T> fetch();

  bool sameData(T a, T b);

  /// Periodic poll: reuses a request already on its way; errors keep the last data on screen.
  Future<void> silentRefresh() => _inFlight ?? reload();

  /// Fresh request in the background (no loading state); errors keep the last data on screen.
  Future<void> reload() {
    final generation = ++_generation;
    final request = () async {
      try {
        final data = await fetch();
        if (generation == _generation) applyData(data);
      } catch (_) {
        // keep showing the last known data
      }
    }();
    _inFlight = request;
    request.whenComplete(() {
      if (identical(_inFlight, request)) _inFlight = null;
    });
    return request;
  }

  /// Pull-to-refresh and retry: keeps the current data on screen while it reloads, shows an error if any.
  Future<void> refresh() async {
    final generation = ++_generation;
    state = AsyncLoading<T>().copyWithPrevious(state);
    final result = await AsyncValue.guard(fetch);
    if (generation != _generation) return;
    if (result is AsyncData<T>) {
      applyData(result.value);
    } else {
      state = result;
    }
  }

  void applyData(T data) {
    final current = state;
    if (current is AsyncData<T> && sameData(current.value, data)) return;
    state = AsyncValue.data(data);
  }
}

class QueueNotifier extends AsyncNotifier<List<QueueEntry>> with _BackgroundLoad<List<QueueEntry>> {
  @override
  Future<List<QueueEntry>> build() => fetch();

  @override
  Future<List<QueueEntry>> fetch() => ref.read(apiServiceProvider).getTodayQueue();

  @override
  bool sameData(List<QueueEntry> a, List<QueueEntry> b) => listEquals(a, b);

  /// Shows the server's answer for the changed guest at once, then re-reads the list in the
  /// background (other guests can move too, e.g. the next one is promoted), without a loading state.
  Future<void> _afterChange(QueueEntry changed) {
    final current = state.valueOrNull;
    if (current != null) {
      applyData([for (final e in current) e.id == changed.id ? changed : e]);
    }
    return reload();
  }

  Future<QueueActionResult> call(int id) async {
    final result = await ref.read(apiServiceProvider).callCustomer(id);
    await _afterChange(result.entry);
    return result;
  }

  Future<QueueEntry> seat(int id) async {
    final entry = await ref.read(apiServiceProvider).seatCustomer(id);
    await _afterChange(entry);
    return entry;
  }

  Future<QueueEntry> skip(int id) async {
    final entry = await ref.read(apiServiceProvider).skipCustomer(id);
    await _afterChange(entry);
    return entry;
  }

  Future<QueueActionResult> cancel(int id) async {
    final result = await ref.read(apiServiceProvider).cancelCustomer(id);
    await _afterChange(result.entry);
    return result;
  }

  Future<QueueActionResult> noShow(int id) async {
    final result = await ref.read(apiServiceProvider).noShowCustomer(id);
    await _afterChange(result.entry);
    return result;
  }

  Future<QueueEntry> updateCustomer(int id, {required String phone, required int partySize, String? customerName}) async {
    final entry = await ref.read(apiServiceProvider).updateCustomer(id, phone: phone, partySize: partySize, customerName: customerName);
    await _afterChange(entry);
    return entry;
  }

  Future<QueueEntry> undoCall(int id) async {
    final entry = await ref.read(apiServiceProvider).undoCall(id);
    await _afterChange(entry);
    return entry;
  }

  Future<QueueEntry> restore(int id) async {
    final entry = await ref.read(apiServiceProvider).restoreCustomer(id);
    await _afterChange(entry);
    return entry;
  }
}

final queueProvider = AsyncNotifierProvider<QueueNotifier, List<QueueEntry>>(QueueNotifier.new);

/// How often the Dashboard and Queue tabs re-check the server while they are on screen, so guests
/// who join, leave or are changed from another phone or the QR page show up without a manual refresh.
/// The Dashboard re-reads its numbers whenever it comes back on screen, so actions elsewhere need
/// not reload it.
const Duration liveRefreshInterval = Duration(seconds: 5);

class DashboardNotifier extends AsyncNotifier<DashboardStats> with _BackgroundLoad<DashboardStats> {
  @override
  Future<DashboardStats> build() {
    ref.watch(apiServiceProvider);
    return fetch();
  }

  @override
  Future<DashboardStats> fetch() => ref.read(apiServiceProvider).getDashboard();

  @override
  bool sameData(DashboardStats a, DashboardStats b) => a == b;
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
