import '../../models/queue_entry.dart';

/// Wait texts shown to the owner, matching the customer's tracking page.
class QueueWaitLabels {
  QueueWaitLabels._();

  static const int shortWaitLimit = 5;

  /// "<5 min" or "20–25 min"; "~21 min" from an older server; null when there is no wait to show.
  static String? buildWaitRange(QueueEntry entry) {
    final low = entry.etaLow;
    final high = entry.etaHigh;
    if (low != null && high != null) {
      return high <= shortWaitLimit ? '<$shortWaitLimit min' : '$low–$high min';
    }
    final minutes = entry.estimatedWaitMinutes;
    return minutes != null && minutes > 0 ? '~$minutes min' : null;
  }

  /// "First in line", "1 group" or "3 groups".
  static String buildGroupsAhead(int groups) {
    if (groups == 0) return 'First in line';
    return groups == 1 ? '1 group' : '$groups groups';
  }
}
