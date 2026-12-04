import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/providers.dart';
import '../../../providers/queue_provider.dart';
import '../../widgets/shared.dart';

/// Whether guests can join the queue (the `queue_enabled` setting), shared by the Dashboard pill
/// and the Queue tab's "Pause / Open Queue" item.
///
/// Read from [settingsProvider]; a toggle shows the new value at once, saves it, then refreshes the
/// settings (and the QR screen, which also depends on it). While the settings reload, the saved value
/// stays on screen, so the pill never flickers back.
class QueueOpenNotifier extends AutoDisposeAsyncNotifier<bool> {
  bool _saving = false;

  @override
  Future<bool> build() async => (await ref.watch(settingsProvider.future)).queueEnabled;

  /// Saves [open]; puts the old value back and rethrows if the server refuses.
  Future<void> save(bool open) async {
    final old = state.valueOrNull;
    if (_saving || old == null) return;
    _saving = true;
    state = AsyncData(open);
    try {
      final saved = await ref.read(apiServiceProvider).updateSettings({'queue_enabled': open});
      state = AsyncData(saved.queueEnabled);
      ref
        ..invalidate(settingsProvider)
        ..invalidate(qrCodeProvider);
      if (saved.queueEnabled != open) throw StateError('queue_enabled not saved');
    } catch (_) {
      state = AsyncData(old);
      rethrow;
    } finally {
      _saving = false;
    }
  }
}

final queueOpenProvider = AsyncNotifierProvider.autoDispose<QueueOpenNotifier, bool>(QueueOpenNotifier.new);

/// Opens or closes the queue and confirms it with a toast.
Future<void> toggleQueueOpen(BuildContext context, WidgetRef ref) async {
  final open = ref.read(queueOpenProvider).valueOrNull;
  if (open == null) return;
  try {
    await ref.read(queueOpenProvider.notifier).save(!open);
    if (context.mounted) {
      AppSnackBar.success(context, open ? 'Queue is now CLOSED' : 'Queue is now OPEN for guests');
    }
  } catch (_) {
    if (context.mounted) AppSnackBar.error(context, 'Could not change the queue. Please try again.');
  }
}
