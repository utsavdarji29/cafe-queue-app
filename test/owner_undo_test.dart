import 'package:cafe_queue_app/models/queue_entry.dart';
import 'package:cafe_queue_app/providers/auth_provider.dart';
import 'package:cafe_queue_app/providers/owner_notifications_provider.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/screens/queue/queue_detail_screen.dart';
import 'package:cafe_queue_app/screens/widgets/undo_snack_bar.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// API double: returns a fixed entry and records the owner's correction calls.
class _RecordingApi implements ApiService {
  _RecordingApi(this.entry);

  QueueEntry entry;
  final calls = <String>[];
  /// Makes the next undo fail like a 422 (guest already changed by another tap).
  bool failNextCorrection = false;

  void _failIfAsked() {
    if (failNextCorrection) {
      failNextCorrection = false;
      entry = _buildEntry({'status': 'waiting'});
      throw Exception('422');
    }
  }

  @override
  Future<QueueEntry> getEntry(int id) async => entry;
  @override
  Future<List<QueueEntry>> getTodayQueue() async => [entry];
  @override
  Future<QueueEntry> undoCall(int id) async {
    _failIfAsked();
    calls.add('undo-call $id');
    return entry = _buildEntry({'status': 'waiting'});
  }
  @override
  Future<QueueEntry> restoreCustomer(int id) async {
    _failIfAsked();
    calls.add('restore $id');
    return entry = _buildEntry({'status': 'waiting'});
  }
  @override
  Future<int> countUnreadOwnerNotifications() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SignedInAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(status: AuthStatus.authenticated, cafeName: 'Brew & Co');
}

QueueEntry _buildEntry(Map<String, dynamic> extra) => QueueEntry.fromJson({
      'id': 7,
      'queue_number': 14,
      'customer_name': 'Asha',
      'phone': '9876543210',
      'party_size': 4,
      'status': 'waiting',
      'created_at': '2026-12-01T09:00:00Z',
      ...extra,
    });

Future<_RecordingApi> _pumpDetail(WidgetTester tester, QueueEntry entry) async {
  final api = _RecordingApi(entry);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      apiServiceProvider.overrideWithValue(api),
      authProvider.overrideWith(_SignedInAuth.new),
      ownerUnreadCountProvider.overrideWith((ref) async => 0),
    ],
    child: const MediaQuery(
      data: MediaQueryData(size: Size(390, 1200)),
      child: MaterialApp(home: QueueDetailScreen(entryId: 7)),
    ),
  ));
  await tester.pump();
  await tester.pump();
  return api;
}

/// Presses a button by its label (works even when another widget overlaps it in the test window).
Future<void> _pressButton(WidgetTester tester, String label) async {
  final button = find.ancestor(of: find.text(label), matching: find.bySubtype<ButtonStyleButton>()).last;
  tester.widget<ButtonStyleButton>(button).onPressed!();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('Owner corrections', () {
    test('reads undo and restore flags, and defaults to off for an older server', () {
      final called = _buildEntry({'status': 'called', 'can_undo_call': true, 'can_restore': false});
      expect(called.canUndoCall, isTrue);
      expect(called.canRestore, isFalse);

      final old = _buildEntry({'status': 'cancelled'});
      expect(old.canUndoCall, isFalse);
      expect(old.canRestore, isFalse);
    });

    testWidgets('a guest called by mistake: one "Undo" card at the top undoes the call', (tester) async {
      final api = await _pumpDetail(tester, _buildEntry({'status': 'called', 'can_undo_call': true}));

      expect(find.text('#14 was called'), findsOneWidget);
      expect(find.text('Was this a mistake? Undo puts them back in the same place.'), findsOneWidget);
      await _pressButton(tester, 'Undo');

      expect(api.calls, ['undo-call 7']);
      expect(find.text('#14 was called'), findsNothing, reason: 'The card goes away once the guest is back.');
      expect(find.text('Done. #14 is back in the queue.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a skipped guest: only the "Undo" card, no second restore button', (tester) async {
      final api = await _pumpDetail(tester, _buildEntry({'status': 'skipped', 'can_restore': true}));

      expect(find.text('#14 was skipped'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(find.text('Restore to Queue'), findsNothing);
      expect(find.text('Cancel Entry'), findsNothing);
      await _pressButton(tester, 'Undo');

      expect(api.calls, ['restore 7']);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('undo of a guest already changed shows the latest state, not an error', (tester) async {
      final api = await _pumpDetail(tester, _buildEntry({'status': 'cancelled', 'can_restore': true}));
      api.failNextCorrection = true;

      await _pressButton(tester, 'Undo');
      await tester.pump(const Duration(seconds: 4));

      expect(find.text('This guest was already updated.'), findsOneWidget);
      expect(find.textContaining('failed'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('"Edit Details" shows while the guest can be edited', (tester) async {
      await _pumpDetail(tester, _buildEntry({'status': 'waiting', 'can_edit': true}));
      expect(find.text('Edit Details'), findsOneWidget);
    });

    testWidgets('"Edit Details" is hidden without the server flag', (tester) async {
      await _pumpDetail(tester, _buildEntry({'status': 'waiting'}));
      expect(find.text('Edit Details'), findsNothing);
    });

    testWidgets('no undo card for a called guest without the server flag', (tester) async {
      await _pumpDetail(tester, _buildEntry({'status': 'called'}));
      expect(find.text('Undo'), findsNothing);
    });

    testWidgets('no undo card for a no-show guest without the server flag', (tester) async {
      await _pumpDetail(tester, _buildEntry({'status': 'no_show'}));
      expect(find.text('Undo'), findsNothing);
    });

    testWidgets('the UNDO bar runs the undo once', (tester) async {
      var undone = 0;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) {
        return TextButton(
          onPressed: () => UndoSnackBar.show(ScaffoldMessenger.of(context), message: '#14 called', onUndo: () async => undone++),
          child: const Text('act'),
        );
      }))));

      await tester.tap(find.text('act'));
      await tester.pumpAndSettle();
      expect(find.text('#14 called'), findsOneWidget);
      expect(find.text('Was this a mistake?'), findsOneWidget);
      await tester.tap(find.text('UNDO'));
      await tester.pumpAndSettle();

      expect(undone, 1);
      expect(find.text('Done. The guest is back in the same place.'), findsOneWidget);
    });
  });
}
