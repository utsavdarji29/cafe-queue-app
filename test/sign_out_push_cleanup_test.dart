// Signing out must stop this phone's push alerts; deleting the account must not call the server again.
import 'dart:async';

import 'package:cafe_queue_app/models/cafe_profile.dart';
import 'package:cafe_queue_app/providers/account_status_provider.dart';
import 'package:cafe_queue_app/providers/auth_provider.dart';
import 'package:cafe_queue_app/providers/cafe_push_notification_provider.dart';
import 'package:cafe_queue_app/providers/providers.dart';
import 'package:cafe_queue_app/providers/queue_provider.dart';
import 'package:cafe_queue_app/screens/account/account_suspension_guard.dart';
import 'package:cafe_queue_app/screens/profile/profile_screen.dart';
import 'package:cafe_queue_app/services/api_service.dart';
import 'package:cafe_queue_app/services/cafe_push_notification_service.dart';
import 'package:cafe_queue_app/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Signed-in auth that records how logout was called instead of clearing anything.
class _RecordingAuth extends AuthNotifier {
  final List<bool> logoutCleanupFlags = [];
  final List<bool> endServerSessionFlags = [];

  @override
  Future<AuthState> build() async => const AuthState(status: AuthStatus.authenticated);

  @override
  Future<void> logout({bool cleanupPushDevice = false, bool endServerSession = false}) async {
    logoutCleanupFlags.add(cleanupPushDevice);
    endServerSessionFlags.add(endServerSession);
  }
}

/// Push service that only counts unregister calls (no Firebase or API in tests).
class _CountingPush implements CafePushNotificationService {
  int unregisterCalls = 0;

  @override
  Future<void> unregisterDevice() async => unregisterCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Real auth notifier that starts signed in, so its own logout runs.
class _SignedInAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async => const AuthState(status: AuthStatus.authenticated);
}

/// API double that records the tokens sent to end the session.
class _LogoutApi implements ApiService {
  final logoutTokens = <String>[];

  @override
  Future<void> logoutOwner(String token) async => logoutTokens.add(token);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Storage double holding one saved token until sign-out clears it.
class _TokenStorage implements StorageService {
  String? token = 'saved-jwt';

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> clearAuth() async => token = null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('sign-out buttons ask to stop push alerts', () {
    testWidgets('profile Sign Out, after confirming', (tester) async {
      final auth = _RecordingAuth();
      await _pumpProfile(tester, auth);

      await _tapProfileSignOut(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
      await tester.pumpAndSettle();

      expect(auth.logoutCleanupFlags, [true]);
      expect(auth.endServerSessionFlags, [true]);
    });

    testWidgets('profile Sign Out, cancelled: nothing happens', (tester) async {
      final auth = _RecordingAuth();
      await _pumpProfile(tester, auth);

      await _tapProfileSignOut(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(auth.logoutCleanupFlags, isEmpty);
    });

    testWidgets('suspended screen Sign out', (tester) async {
      final auth = _RecordingAuth();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authProvider.overrideWith(() => auth),
          accountSuspendedProvider.overrideWith((ref) => true),
          suspensionReasonProvider.overrideWith((ref) => null),
          supportDetailsProvider.overrideWith((ref) => const {}),
          settingsProvider.overrideWith((ref) => Completer<Never>().future),
        ],
        child: const MaterialApp(home: AccountSuspensionGuard(child: Scaffold(body: Text('Dashboard')))),
      ));
      await tester.pump();
      tester.takeException();

      await tester.tap(find.text('Sign Out'));
      await tester.pump();

      expect(auth.logoutCleanupFlags, [true]);
      expect(auth.endServerSessionFlags, [true]);
    });
  });

  group('logout itself', () {
    test('with cleanup it unregisters this phone and signs out', () async {
      final container = _containerWithPush();
      final push = container.read(cafePushNotificationProvider) as _CountingPush;
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).logout(cleanupPushDevice: true);

      expect(push.unregisterCalls, 1);
      expect(container.read(authProvider).value?.status, AuthStatus.unauthenticated);
    });

    test('ending the server session sends the saved token, then signs out', () async {
      final api = _LogoutApi();
      final container = ProviderContainer(overrides: [
        authProvider.overrideWith(_SignedInAuth.new),
        cafePushNotificationProvider.overrideWithValue(_CountingPush()),
        apiServiceProvider.overrideWithValue(api),
        storageServiceProvider.overrideWithValue(_TokenStorage()),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).logout(cleanupPushDevice: true, endServerSession: true);
      await Future<void>.delayed(Duration.zero);

      expect(api.logoutTokens, ['saved-jwt']);
      expect(container.read(authProvider).value?.status, AuthStatus.unauthenticated);
    });

    test('a 401 sign-out (token already invalid) does not call the server', () async {
      final api = _LogoutApi();
      final container = ProviderContainer(overrides: [
        authProvider.overrideWith(_SignedInAuth.new),
        apiServiceProvider.overrideWithValue(api),
        storageServiceProvider.overrideWithValue(_TokenStorage()),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).logout();
      await Future<void>.delayed(Duration.zero);

      expect(api.logoutTokens, isEmpty);
    });

    test('without cleanup (deleted account) it signs out without calling push', () async {
      final container = _containerWithPush();
      final push = container.read(cafePushNotificationProvider) as _CountingPush;
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).logout(cleanupPushDevice: false);

      expect(push.unregisterCalls, 0);
      expect(container.read(authProvider).value?.status, AuthStatus.unauthenticated);
    });
  });
}

/// Profile screen with a fixed cafe profile and the given auth.
Future<void> _pumpProfile(WidgetTester tester, _RecordingAuth auth) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authProvider.overrideWith(() => auth),
      profileProvider.overrideWith((ref) async => const CafeProfile(id: 1, name: 'Demo Cafe', slug: 'demo-cafe', plan: 'free')),
    ],
    child: const MaterialApp(home: ProfileScreen()),
  ));
  await tester.pumpAndSettle();
}

/// Scrolls to the Sign Out row and opens its confirm dialog.
Future<void> _tapProfileSignOut(WidgetTester tester) async {
  final row = find.text('Sign Out');
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Provider container with a signed-in auth and a counting push service.
ProviderContainer _containerWithPush() {
  final container = ProviderContainer(overrides: [
    authProvider.overrideWith(_SignedInAuth.new),
    cafePushNotificationProvider.overrideWithValue(_CountingPush()),
  ]);
  addTearDown(container.dispose);
  return container;
}
