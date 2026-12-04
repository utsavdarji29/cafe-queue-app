import 'package:flutter/foundation.dart' show listEquals;
import 'queue_entry.dart';

class DashboardStats {
  final int waiting;
  final int next;
  final int called;
  final int seated;
  final int noShow;
  final int cancelled;
  final int skipped;
  /// The cafe's minutes per party (its wait estimate), shown as "Avg. Wait".
  final int averageMinutesPerParty;
  final QueueEntry? nextCustomer;

  const DashboardStats({
    required this.waiting,
    required this.next,
    required this.called,
    required this.seated,
    required this.noShow,
    required this.cancelled,
    required this.skipped,
    required this.averageMinutesPerParty,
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
        averageMinutesPerParty: _readInt(json['average_minutes_per_party']),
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

  List<Object?> get _fields => [waiting, next, called, seated, noShow, cancelled, skipped, averageMinutesPerParty, nextCustomer];

  /// Same numbers as another snapshot, so a background refresh that changed nothing skips the redraw.
  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DashboardStats && listEquals(_fields, other._fields);

  @override
  int get hashCode => Object.hashAll(_fields);
}
