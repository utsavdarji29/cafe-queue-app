import 'dart:async';

import 'package:flutter/material.dart';

import '../../config/app_theme.dart';

/// Large "#5 called · Message to guest in 8s · UNDO" bar after Call, Cancel or No-show in the queue
/// list, so a mistaken tap can be fixed in one tap.
///
/// The server holds the guest's WhatsApp/SMS until the bar closes, so an UNDO tapped while the bar is
/// visible means the guest gets no message at all.
class UndoSnackBar {
  UndoSnackBar._();

  /// How long the bar stays when the server does not say (older servers).
  static const Duration defaultVisibleFor = Duration(seconds: 10);

  /// Shows [message] with a big UNDO button that runs [onUndo].
  ///
  /// [visibleFor] is the server's undo window. With [messageHoldSeconds] the bar counts down to the
  /// guest's message; without it (the cafe sends no messages) it simply asks "Was this a mistake?".
  /// If the guest was already changed (for example restored from the detail screen), it says so calmly.
  /// Takes the messenger (read before the action) because the card may be rebuilt away after it.
  static void show(
    ScaffoldMessengerState messenger, {
    required String message,
    required Future<void> Function() onUndo,
    Duration? visibleFor,
    int? messageHoldSeconds,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: visibleFor ?? defaultVisibleFor,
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
              _UndoHint(messageHoldSeconds: messageHoldSeconds),
            ]),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () async {
              messenger.hideCurrentSnackBar();
              try {
                await onUndo();
                messenger.showSnackBar(_buildNote(messageHoldSeconds != null
                    ? 'Undone. The guest is back in the same place and gets no message.'
                    : 'Done. The guest is back in the same place.'));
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

/// Second line of the bar: a live countdown to the guest's message, or "Was this a mistake?".
class _UndoHint extends StatefulWidget {
  const _UndoHint({required this.messageHoldSeconds});

  final int? messageHoldSeconds;

  @override
  State<_UndoHint> createState() => _UndoHintState();
}

class _UndoHintState extends State<_UndoHint> {
  Timer? _ticker;
  late int _secondsLeft = widget.messageHoldSeconds ?? 0;

  @override
  void initState() {
    super.initState();
    if (widget.messageHoldSeconds != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() => _secondsLeft = _secondsLeft > 0 ? _secondsLeft - 1 : 0);
        if (_secondsLeft == 0) timer.cancel();
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String text;
    if (widget.messageHoldSeconds == null) {
      text = 'Was this a mistake?';
    } else if (_secondsLeft > 0) {
      text = 'Message to guest in ${_secondsLeft}s · Was this a mistake?';
    } else {
      text = 'Message is being sent to the guest';
    }

    return Text(
      text,
      style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}
