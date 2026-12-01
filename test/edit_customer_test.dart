import 'package:cafe_queue_app/models/queue_entry.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/screens/queue/widgets/edit_customer_sheet.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// API double that records edits and can answer 409 like the server does for a duplicate phone.
class _EditApi implements ApiService {
  final edits = <Map<String, dynamic>>[];
  bool answerDuplicate = false;

  @override
  Future<QueueEntry> updateCustomer(int id, {required String phone, required int partySize, String? customerName}) async {
    if (answerDuplicate) {
      final request = RequestOptions(path: '/queue/$id');
      throw DioException(requestOptions: request, response: Response(requestOptions: request, statusCode: 409));
    }
    edits.add({'id': id, 'phone': phone, 'party_size': partySize, 'customer_name': customerName});
    return _buildEntry({'phone': phone, 'party_size': partySize, 'customer_name': customerName});
  }

  @override
  Future<List<QueueEntry>> getTodayQueue() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

QueueEntry _buildEntry(Map<String, dynamic> extra) => QueueEntry.fromJson({
      'id': 7,
      'queue_number': 14,
      'customer_name': 'Asha',
      'phone': '9876543210',
      'party_size': 2,
      'status': 'waiting',
      'can_edit': true,
      'created_at': '2026-12-01T09:00:00Z',
      ...extra,
    });

/// Opens the sheet from a button; [result] receives what the sheet returns.
Future<_EditApi> _openSheet(WidgetTester tester, List<QueueEntry?> result) async {
  final api = _EditApi();
  await tester.pumpWidget(ProviderScope(
    overrides: [apiServiceProvider.overrideWithValue(api)],
    child: MaterialApp(home: Scaffold(body: Builder(builder: (context) {
      return TextButton(
        onPressed: () async => result.add(await showEditCustomerSheet(context, _buildEntry({}))),
        child: const Text('open'),
      );
    }))),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return api;
}

Future<void> _pressSave(WidgetTester tester) async {
  tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Changes')).onPressed!();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('reads can_edit and defaults to off for an older server', () {
    expect(_buildEntry({}).canEdit, isTrue);
    expect(QueueEntry.fromJson({'id': 1, 'queue_number': 1, 'status': 'waiting'}).canEdit, isFalse);
  });

  testWidgets('saves the corrected party size, name and phone', (tester) async {
    final result = <QueueEntry?>[];
    final api = await _openSheet(tester, result);

    expect(find.text('Edit details · #14'), findsOneWidget);
    await tester.tap(find.byTooltip('More people'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), '9123456789');
    await tester.pump();
    expect(find.text('The tracking link will be sent to this new number.'), findsOneWidget);
    await _pressSave(tester);

    expect(api.edits, [{'id': 7, 'phone': '9123456789', 'party_size': 3, 'customer_name': 'Asha'}]);
    expect(result.single?.partySize, 3);
  });

  testWidgets('an empty or too short phone is stopped before sending', (tester) async {
    final api = await _openSheet(tester, []);

    await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), '');
    await _pressSave(tester);
    expect(find.text('Phone number is required'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), '12345');
    await _pressSave(tester);
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(api.edits, isEmpty);
  });

  testWidgets("a phone already in today's queue is shown under the phone field", (tester) async {
    final api = await _openSheet(tester, []);
    api.answerDuplicate = true;

    await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), '9000000001');
    await _pressSave(tester);

    expect(find.text("This phone is already in today's queue"), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget, reason: 'The sheet stays open to fix it.');
  });
}
