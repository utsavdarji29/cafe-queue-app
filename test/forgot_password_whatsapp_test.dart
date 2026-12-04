import 'package:cafe_queue_app/models/cafe_settings.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/screens/auth/forgot_password_screen.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// API double: records the phone numbers a reset code was asked for.
class _ForgotApi implements ApiService {
  final phones = <String>[];

  @override
  Future<void> forgotPassword({required String phone}) async => phones.add(phone);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('a café without a saved channel uses WhatsApp', () {
    expect(CafeSettings.fromJson(const {}).notificationChannel, 'whatsapp');
    expect(CafeSettings.fromJson(const {'notification_channel': 'sms'}).notificationChannel, 'sms');
  });

  testWidgets('forgot password says the code comes on WhatsApp or SMS and stays valid 10 minutes', (tester) async {
    final api = _ForgotApi();
    await tester.pumpWidget(ProviderScope(
      overrides: [apiServiceProvider.overrideWithValue(api)],
      child: const MaterialApp(home: ForgotPasswordScreen()),
    ));

    expect(find.textContaining('6-digit code on WhatsApp or SMS'), findsOneWidget);
    expect(find.textContaining('via SMS'), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, '9876543210');
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(api.phones, ['9876543210']);
    expect(find.textContaining('10:00'), findsOneWidget);

    // One minute later the code is still valid (it used to expire after 60 seconds).
    await tester.pump(const Duration(seconds: 61));
    expect(find.textContaining('08:59'), findsOneWidget);
    expect(find.textContaining('OTP has expired'), findsNothing);

    // Leave no timer running after the test.
    await tester.pumpWidget(const SizedBox());
  });
}
