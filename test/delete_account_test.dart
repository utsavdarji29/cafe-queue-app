// Delete Account lives on the Profile screen, after Sign Out, and needs the current password.
import 'package:cafe_queue_app/models/cafe_profile.dart';
import 'package:cafe_queue_app/models/cafe_settings.dart';
import 'package:cafe_queue_app/providers/auth_provider.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/providers/queue_provider.dart';
import 'package:cafe_queue_app/screens/profile/profile_screen.dart';
import 'package:cafe_queue_app/screens/settings/settings_screen.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// API double: records the password sent to delete, or fails like the server would.
class _DeleteApi implements ApiService {
  final deletePasswords = <String>[];
  String? serverError;

  @override
  Future<void> deleteAccount({required String currentPassword}) async {
    if (serverError != null) {
      final request = RequestOptions(path: '/account');
      throw DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 422, data: {'error': serverError}),
      );
    }
    deletePasswords.add(currentPassword);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Signed-in auth that records logout calls instead of clearing anything.
class _RecordingAuth extends AuthNotifier {
  final logoutCleanupFlags = <bool>[];

  @override
  Future<AuthState> build() async => const AuthState(status: AuthStatus.authenticated);

  @override
  Future<void> logout({bool cleanupPushDevice = false}) async => logoutCleanupFlags.add(cleanupPushDevice);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('the row is on Profile, below Sign Out', (tester) async {
    await _pumpProfile(tester, _DeleteApi(), _RecordingAuth());

    final deleteRow = find.text('Delete Account');
    await tester.ensureVisible(deleteRow);
    expect(deleteRow, findsOneWidget);
    expect(tester.getTopLeft(deleteRow).dy, greaterThan(tester.getTopLeft(find.text('Sign Out')).dy));
  });

  testWidgets('Settings no longer shows Delete Account', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsProvider.overrideWith((ref) async => CafeSettings.fromJson(const {})),
      ],
      child: const MaterialApp(home: SettingsScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Delete Account'), findsNothing);
  });

  testWidgets('correct password deletes the account and signs out without push cleanup', (tester) async {
    final api = _DeleteApi();
    final auth = _RecordingAuth();
    await _pumpProfile(tester, api, auth);

    await _openDeleteDialog(tester);
    await tester.enterText(find.byType(TextField), 'secret123');
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();

    expect(api.deletePasswords, ['secret123']);
    expect(auth.logoutCleanupFlags, [false]);
  });

  testWidgets('Cancel changes nothing', (tester) async {
    final api = _DeleteApi();
    final auth = _RecordingAuth();
    await _pumpProfile(tester, api, auth);

    await _openDeleteDialog(tester);
    await tester.enterText(find.byType(TextField), 'secret123');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(api.deletePasswords, isEmpty);
    expect(auth.logoutCleanupFlags, isEmpty);
  });

  testWidgets('empty password keeps the dialog open and sends nothing', (tester) async {
    final api = _DeleteApi();
    final auth = _RecordingAuth();
    await _pumpProfile(tester, api, auth);

    await _openDeleteDialog(tester);
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();

    expect(find.text('Delete permanently'), findsOneWidget);
    expect(api.deletePasswords, isEmpty);
    expect(auth.logoutCleanupFlags, isEmpty);
  });

  testWidgets('server error is shown and the owner stays signed in', (tester) async {
    final api = _DeleteApi()..serverError = 'Close the queue before deleting the account.';
    final auth = _RecordingAuth();
    await _pumpProfile(tester, api, auth);

    await _openDeleteDialog(tester);
    await tester.enterText(find.byType(TextField), 'secret123');
    await tester.tap(find.text('Delete permanently'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Close the queue before deleting the account.'), findsOneWidget);
    expect(auth.logoutCleanupFlags, isEmpty);
    await tester.pump(const Duration(seconds: 4));
  });
}

/// Profile screen with a fixed cafe, the given API and auth.
Future<void> _pumpProfile(WidgetTester tester, _DeleteApi api, _RecordingAuth auth) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      apiServiceProvider.overrideWithValue(api),
      authProvider.overrideWith(() => auth),
      profileProvider.overrideWith((ref) async => const CafeProfile(id: 1, name: 'Demo Cafe', slug: 'demo-cafe', plan: 'free')),
    ],
    child: const MaterialApp(home: ProfileScreen()),
  ));
  await tester.pumpAndSettle();
}

/// Scrolls to Delete Account and opens the password dialog.
Future<void> _openDeleteDialog(WidgetTester tester) async {
  final row = find.text('Delete Account');
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}
