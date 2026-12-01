import 'package:flutter/material.dart';

import '../../config/app_theme.dart';

/// Large "#5 called · Was this a mistake? UNDO" bar after Call, Cancel or No-show in the queue list,
/// so a mistaken tap can be fixed in one tap.
class UndoSnackBar {
  UndoSnackBar._();

  static const Duration visibleFor = Duration(seconds: 10);

  /// Shows [message] with a big UNDO button that runs [onUndo].
  /// If the guest was already changed (for example restored from the detail screen), it says so calmly.
  /// Takes the messenger (read before the action) because the card may be rebuilt away after it.
  static void show(ScaffoldMessengerState messenger, {required String message, required Future<void> Function() onUndo}) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: visibleFor,
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.brownDark,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(children: [
          const Icon(Icons.undo_rounded, color: AppTheme.amber, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(message, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Was this a mistake?', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () async {
              messenger.hideCurrentSnackBar();
              try {
                await onUndo();
                messenger.showSnackBar(_buildNote('Done. The guest is back in the same place.'));
              } catch (_) {
                messenger.showSnackBar(_buildNote('This guest was already updated.'));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.amber,
              foregroundColor: AppTheme.brownDark,
              minimumSize: const Size(72, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('UNDO', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      ));
  }

  /// Short follow-up note after an undo.
  static SnackBar _buildNote(String text) => SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      );
}
