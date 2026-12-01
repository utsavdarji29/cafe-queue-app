import 'package:cafe_queue_app/models/queue_entry.dart';
import 'package:cafe_queue_app/screens/widgets/queue_wait_labels.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds an entry from API json with the given extra fields.
QueueEntry buildEntry(Map<String, dynamic> extra) => QueueEntry.fromJson({
      'id': 1,
      'queue_number': 7,
      'phone': '9876543210',
      'status': 'waiting',
      'position': 1,
      'created_at': '2026-11-30T19:00:00+00:00',
      ...extra,
    });

void main() {
  group('Smart ETA in the owner app', () {
    test('shows the same range as the customer page', () {
      final entry = buildEntry({'estimated_wait_minutes': 21, 'groups_ahead': 2, 'eta_low': 20, 'eta_high': 25, 'eta_slower': false});

      expect(QueueWaitLabels.buildWaitRange(entry), '20–25 min');
      expect(entry.groupsAhead, 2);
      expect(entry.etaSlower, isFalse);
    });

    test('a short wait shows as under 5 min', () {
      expect(QueueWaitLabels.buildWaitRange(buildEntry({'eta_low': 0, 'eta_high': 5})), '<5 min');
    });

    test('a long wait uses steps of 10', () {
      expect(QueueWaitLabels.buildWaitRange(buildEntry({'eta_low': 40, 'eta_high': 50})), '40–50 min');
    });

    test('a called guest has no ahead and no wait', () {
      final entry = buildEntry({'status': 'called', 'estimated_wait_minutes': 0, 'groups_ahead': null, 'eta_low': null, 'eta_high': null});

      expect(entry.groupsAhead, isNull);
      expect(QueueWaitLabels.buildWaitRange(entry), isNull);
    });

    test('an older server without the range still shows its minutes', () {
      final entry = buildEntry({'estimated_wait_minutes': 15});

      expect(QueueWaitLabels.buildWaitRange(entry), '~15 min');
      expect(entry.groupsAhead, isNull);
      expect(entry.etaSlower, isFalse);
    });

    test('slower than usual is read from the server', () {
      expect(buildEntry({'eta_low': 10, 'eta_high': 15, 'eta_slower': true}).etaSlower, isTrue);
    });

    test('groups ahead read like the customer page', () {
      expect(QueueWaitLabels.buildGroupsAhead(0), 'First in line');
      expect(QueueWaitLabels.buildGroupsAhead(1), '1 group');
      expect(QueueWaitLabels.buildGroupsAhead(3), '3 groups');
    });
  });
}
