import 'package:cafe_queue_app/providers/account_status_provider.dart';
import 'package:cafe_queue_app/models/cafe_settings.dart';
import 'package:cafe_queue_app/providers/auth_provider.dart';
import 'package:cafe_queue_app/providers/queue_provider.dart';
import 'package:cafe_queue_app/screens/account/account_suspension_guard.dart';
import 'package:cafe_queue_app/screens/account/account_suspended_screen.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeAuth extends AuthNotifier {
  final AuthStatus status;
  _FakeAuth(this.status);

  @override
  Future<AuthState> build() async => AuthState(status: status);
}

Future<void> _pumpGuard(
  WidgetTester tester, {
  required bool suspended,
  String? reason,
  AuthStatus status = AuthStatus.authenticated,
  Map<String, dynamic> loginSupport = const {},
  Map<String, dynamic> settingsSupport = const {},
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountSuspendedProvider.overrideWith((ref) => suspended),
        suspensionReasonProvider.overrideWith((ref) => reason),
        authProvider.overrideWith(() => _FakeAuth(status)),
        supportDetailsProvider.overrideWith((ref) => loginSupport),
        // No real API in tests: settings answer from memory.
        settingsProvider.overrideWith((ref) async => CafeSettings.fromJson({'support': settingsSupport})),
      ],
      child: const MaterialApp(
        home: AccountSuspensionGuard(child: Scaffold(body: Text('Dashboard'))),
      ),
    ),
  );
  await tester.pump();
  tester.takeException();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('shows the reason only while the account is suspended', (
    tester,
  ) async {
    const reason = 'Please confirm your cafe details.';
    await _pumpGuard(tester, suspended: true, reason: reason);
    expect(find.text(reason), findsOneWidget);
  });

  testWidgets('suspended account sees the block on any screen', (tester) async {
    await _pumpGuard(tester, suspended: true);
    expect(find.byType(AccountSuspendedScreen), findsOneWidget);
    expect(find.text('Check Again'), findsOneWidget);
  });

  testWidgets('support details from login show on the block screen', (tester) async {
    await _pumpGuard(tester, suspended: true, loginSupport: {'phone': '+91 90000 11111'});
    expect(find.text('+91 90000 11111'), findsOneWidget);
  });

  testWidgets('without login support details, the block screen falls back to settings', (tester) async {
    await _pumpGuard(tester, suspended: true, settingsSupport: {'email': 'help@cafequeue.in'});
    await tester.pump();
    expect(find.text('help@cafequeue.in'), findsOneWidget);
  });

  testWidgets('active account sees the app', (tester) async {
    await _pumpGuard(tester, suspended: false);
    expect(find.byType(AccountSuspendedScreen), findsNothing);
  });

  testWidgets('signed-out user is not blocked', (tester) async {
    await _pumpGuard(
      tester,
      suspended: true,
      status: AuthStatus.unauthenticated,
    );
    expect(find.byType(AccountSuspendedScreen), findsNothing);
  });

  test('support contacts sent with a suspension are read for the block screen', () {
    expect(
      ApiService.suspensionSupport({'code': 'account_suspended', 'support': {'phone': '+91 90000 11111'}}),
      {'phone': '+91 90000 11111'},
    );
    expect(ApiService.suspensionSupport({'code': 'account_suspended'}), isEmpty, reason: 'Older server: no contacts.');
    expect(ApiService.suspensionSupport({'code': 'account_suspended', 'support': []}), isEmpty, reason: 'PHP sends [] for an empty list.');
  });

  test('only the account_suspended code counts as a suspension', () {
    expect(
      ApiService.isSuspendedResponse(403, {'code': 'account_suspended'}),
      isTrue,
    );
    expect(
      ApiService.isSuspendedResponse(403, {'error': 'Access denied'}),
      isFalse,
    );
    expect(
      ApiService.isSuspendedResponse(401, {'code': 'account_suspended'}),
      isFalse,
    );
  });
}
