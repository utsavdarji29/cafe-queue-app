
import 'package:cafe_queue_app/models/owner_notification.dart';
import 'package:cafe_queue_app/providers/owner_notifications_provider.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/screens/notifications/owner_notifications_screen.dart';
import 'package:cafe_queue_app/screens/notifications/widgets/in_app_notification_banner.dart';
import 'package:cafe_queue_app/screens/notifications/widgets/notification_time_label.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Records read calls; can be told to fail.
class _FakeApi implements ApiService {
  final readIds = <int>[];
  var markAllCalls = 0;
  var fail = false;

  @override
  Future<void> markOwnerNotificationRead(int id) async {
    if (fail) throw Exception('offline');
    readIds.add(id);
  }

  @override
  Future<void> markAllOwnerNotificationsRead() async {
    if (fail) throw Exception('offline');
    markAllCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Builds a notification created [age] ago.
OwnerNotification _notification(int id, String type, Duration age, {bool read = false}) =>
    OwnerNotification.fromJson({
      'id': id,
      'type': type,
      'created_at': DateTime.now().subtract(age).toUtc().toIso8601String(),
      'read': read,
    });

/// Pumps the inbox with a fixed first page and the fake API.
Future<_FakeApi> _pumpInbox(
  WidgetTester tester,
  List<OwnerNotification> items, {
  int unread = 0,
}) async {
  final api = _FakeApi();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiServiceProvider.overrideWithValue(api),
        ownerUnreadCountProvider.overrideWith((ref) async => unread),
        ownerNotificationsProvider(null).overrideWith(
          (ref) async => (items: items, nextCursor: null),
        ),
      ],
      child: const MaterialApp(home: OwnerNotificationsScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('time labels', () {
    final now = DateTime(2026, 11, 26, 15, 0);

    test('groups into today, yesterday, this week and earlier', () {
      expect(findDateSection(DateTime(2026, 11, 26, 0, 5), now), NotificationDateSection.today);
      expect(findDateSection(DateTime(2026, 11, 25, 23, 59), now), NotificationDateSection.yesterday);
      expect(findDateSection(DateTime(2026, 11, 21), now), NotificationDateSection.thisWeek);
      expect(findDateSection(DateTime(2026, 11, 2), now), NotificationDateSection.earlier);
    });

    test('formats short relative times', () {
      expect(formatRelativeTime(now.subtract(const Duration(seconds: 20)), now), 'Just now');
      expect(formatRelativeTime(now.subtract(const Duration(minutes: 5)), now), '5m');
      expect(formatRelativeTime(now.subtract(const Duration(hours: 3)), now), '3h');
      expect(formatRelativeTime(DateTime(2026, 11, 25, 22), now), 'Yesterday');
      expect(formatRelativeTime(DateTime(2026, 11, 2), now), '2 Nov');
      expect(formatRelativeTime(DateTime(2025, 11, 2), now), '2 Nov 2025');
    });
  });

  testWidgets('empty inbox shows the empty state', (tester) async {
    await _pumpInbox(tester, []);
    expect(find.text('No notifications yet'), findsOneWidget);
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('groups notifications under date headings', (tester) async {
    await _pumpInbox(tester, [
      _notification(3, 'queue_closed', const Duration(minutes: 5)),
      _notification(2, 'plan_changed', const Duration(days: 1)),
      _notification(1, 'account_created', const Duration(days: 30), read: true),
    ], unread: 2);

    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('YESTERDAY'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);
    expect(find.text('Queue setting turned off'), findsOneWidget);
    expect(find.text('2 UNREAD UPDATES'), findsOneWidget);
  });

  testWidgets('unread filter hides read notifications', (tester) async {
    await _pumpInbox(tester, [
      _notification(2, 'queue_closed', const Duration(minutes: 5)),
      _notification(1, 'account_created', const Duration(minutes: 9), read: true),
    ], unread: 1);

    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();
    expect(find.text('Queue setting turned off'), findsOneWidget);
    expect(find.text('Welcome to Cafe Queue'), findsNothing);
  });

  testWidgets('opening a notification shows details and marks it read', (tester) async {
    final api = await _pumpInbox(tester, [
      _notification(7, 'plan_changed', const Duration(minutes: 5)),
    ], unread: 1);
    expect(find.byKey(const ValueKey('unread-dot-7')), findsOneWidget);

    await tester.tap(find.text('Cafe plan updated'));
    await tester.pumpAndSettle();

    expect(api.readIds, [7]);
    expect(find.text('View plan'), findsOneWidget);
    expect(find.text('PLAN'), findsOneWidget);
    expect(find.byKey(const ValueKey('unread-dot-7')), findsNothing);
  });

  testWidgets('swiping an unread row marks it read', (tester) async {
    final api = await _pumpInbox(tester, [
      _notification(4, 'queue_opened', const Duration(minutes: 5)),
    ], unread: 1);

    await tester.drag(find.text('Queue setting turned on'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(api.readIds, [4]);
    expect(find.text('Queue setting turned on'), findsOneWidget);
    expect(find.byKey(const ValueKey('unread-dot-4')), findsNothing);
  });

  testWidgets('mark all read clears every unread dot', (tester) async {
    final api = await _pumpInbox(tester, [
      _notification(2, 'queue_closed', const Duration(minutes: 5)),
      _notification(1, 'plan_changed', const Duration(minutes: 9)),
    ], unread: 2);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();

    expect(api.markAllCalls, 1);
    expect(find.byKey(const ValueKey('unread-dot-1')), findsNothing);
    expect(find.byKey(const ValueKey('unread-dot-2')), findsNothing);
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('a failed read restores the unread dot', (tester) async {
    final api = _FakeApi()..fail = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiServiceProvider.overrideWithValue(api),
          ownerUnreadCountProvider.overrideWith((ref) async => 1),
          ownerNotificationsProvider(null).overrideWith(
            (ref) async => (
              items: [_notification(5, 'queue_closed', const Duration(minutes: 1))],
              nextCursor: null,
            ),
          ),
        ],
        child: const MaterialApp(home: OwnerNotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Queue setting turned off'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('unread-dot-5')), findsOneWidget);
    expect(find.text('Could not mark this update as read.'), findsOneWidget);
  });

  testWidgets('in-app banner shows, opens on tap and hides itself', (tester) async {
    final overlayKey = GlobalKey<OverlayState>();
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Overlay(
          key: overlayKey,
          initialEntries: [OverlayEntry(builder: (_) => const SizedBox())],
        ),
      ),
    );

    InAppNotificationBanner.show(
      overlay: overlayKey.currentState!,
      title: 'Cafe account suspended',
      body: 'An admin paused access to your cafe.',
      onOpen: () => opened++,
    );
    await tester.pumpAndSettle();
    expect(find.text('Cafe account suspended'), findsOneWidget);

    await tester.tap(find.text('Cafe account suspended'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.text('Cafe account suspended'), findsNothing);

    InAppNotificationBanner.show(
      overlay: overlayKey.currentState!,
      title: 'Second update',
      onOpen: () {},
      visibleFor: const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Second update'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Second update'), findsNothing);
  });
}
