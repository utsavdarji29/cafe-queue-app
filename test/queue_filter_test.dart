import 'package:cafe_queue_app/screens/queue/today_queue_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Queue list filter', () {
    test('Active shows only guests still in the queue', () {
      for (final status in ['waiting', 'next', 'called']) {
        expect(QueueFilter.active.matches(status), isTrue, reason: status);
      }
      for (final status in ['seated', 'cancelled', 'no_show', 'skipped']) {
        expect(QueueFilter.active.matches(status), isFalse, reason: status);
      }
    });

    test('Active is the first pill and the default', () {
      expect(QueueFilter.values.first, QueueFilter.active);
      expect(QueueFilter.active.label, 'Active');

      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(queueFilterProvider), QueueFilter.active);
    });

    test('All still shows every guest', () {
      for (final status in ['waiting', 'next', 'called', 'seated', 'cancelled', 'no_show', 'skipped']) {
        expect(QueueFilter.all.matches(status), isTrue, reason: status);
      }
    });
  });
}
