import 'queue_entry.dart';

/// Answer to Call, Cancel or No-show: the updated guest plus how long the action can still be undone.
///
/// The server holds the guest's WhatsApp/SMS for that time, so an action undone before the undo bar
/// closes sends no message at all.
class QueueActionResult {
  /// Used when an older server does not say how long the undo window is.
  static const Duration defaultUndoWindow = Duration(seconds: 10);

  final QueueEntry entry;

  /// How long the undo bar stays on screen.
  final Duration undoWindow;

  /// Seconds before the guest's message is sent; null when this cafe sends no messages.
  final int? messageHoldSeconds;

  const QueueActionResult({
    required this.entry,
    this.undoWindow = defaultUndoWindow,
    this.messageHoldSeconds,
  });

  factory QueueActionResult.fromJson(Map<String, dynamic> json) {
    final undoSeconds = json['undo_seconds'];
    final holdSeconds = json['message_hold_seconds'];

    return QueueActionResult(
      entry: QueueEntry.fromJson(json['entry'] as Map<String, dynamic>),
      undoWindow: undoSeconds is int && undoSeconds > 0 ? Duration(seconds: undoSeconds) : defaultUndoWindow,
      messageHoldSeconds: holdSeconds is int && holdSeconds > 0 ? holdSeconds : null,
    );
  }
}
