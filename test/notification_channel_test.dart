// Until SMS (DLT) is approved, a café can only pick WhatsApp; SMS and Both are shown but disabled.
import 'package:cafe_queue_app/models/cafe_settings.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/providers/queue_provider.dart';
import 'package:cafe_queue_app/screens/settings/settings_screen.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// API double: records every settings change the screen tries to save.
class _SettingsApi implements ApiService {
  final savedChanges = <Map<String, dynamic>>[];

  @override
  Future<CafeSettings> updateSettings(Map<String, dynamic> data) async {
    savedChanges.add(data);
    return CafeSettings.fromJson({'notification_channel': data['notification_channel'] ?? 'whatsapp'});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_SettingsApi> _pumpSettings(WidgetTester tester, String channel) async {
  final api = _SettingsApi();
  // A phone-sized screen, so every channel row is on screen.
  tester.view.physicalSize = const Size(412, 915) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      apiServiceProvider.overrideWithValue(api),
      settingsProvider.overrideWith((ref) async => CafeSettings.fromJson({'notification_channel': channel})),
    ],
    child: const MaterialApp(home: SettingsScreen()),
  ));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('a café without a saved channel uses WhatsApp', () {
    expect(CafeSettings.fromJson(const {}).notificationChannel, 'whatsapp');
    expect(CafeSettings.fromJson(const {'notification_channel': 'sms'}).notificationChannel, 'sms');
  });

  testWidgets('SMS and Both say "Coming soon" and cannot be picked', (tester) async {
    final api = await _pumpSettings(tester, 'whatsapp');

    expect(find.text('Coming soon'), findsNWidgets(2));
    expect(find.text('Message via WhatsApp'), findsOneWidget);

    for (final label in ['SMS', 'Both']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(api.savedChanges, isEmpty);
  });

  testWidgets('WhatsApp can still be picked', (tester) async {
    final api = await _pumpSettings(tester, 'sms');

    await tester.ensureVisible(find.text('WhatsApp'));
    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    // Let the saved-message toast finish.
    await tester.pump(const Duration(seconds: 5));

    expect(api.savedChanges, [{'notification_channel': 'whatsapp'}]);
  });
}
