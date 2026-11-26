import 'queue_entry.dart';

class DashboardStats {
  final int waiting;
  final int next;
  final int called;
  final int seated;
  final int noShow;
  final int cancelled;
  final int skipped;
  final int avgWaitMinutes;
  final QueueEntry? nextCustomer;

  const DashboardStats({
    required this.waiting,
    required this.next,
    required this.called,
    required this.seated,
    required this.noShow,
    required this.cancelled,
    required this.skipped,
    required this.avgWaitMinutes,
    this.nextCustomer,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        waiting: _readInt(json['waiting']),
        next: _readInt(json['next']),
        called: _readInt(json['called']),
        seated: _readInt(json['seated']),
        noShow: _readInt(json['no_show']),
        cancelled: _readInt(json['cancelled']),
        skipped: _readInt(json['skipped']),
        avgWaitMinutes: _readInt(json['avg_wait_minutes']),
        nextCustomer: json['next_customer'] is Map<String, dynamic>
            ? QueueEntry.fromJson(json['next_customer'] as Map<String, dynamic>)
            : null,
      );

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  int get totalActive => waiting + next + called;
}
