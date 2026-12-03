import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'account_status_provider.dart';
import 'cafe_push_notification_provider.dart';
import '../services/api_service.dart';
import 'providers.dart';
import 'queue_provider.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final String? cafeName;
  final int? cafeId;

  const AuthState({
    required this.status,
    this.cafeName,
    this.cafeId,
  });

  const AuthState.unknown()         : status = AuthStatus.unknown,       cafeName = null, cafeId = null;
  const AuthState.unauthenticated() : status = AuthStatus.unauthenticated, cafeName = null, cafeId = null;
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  bool _loggingOut = false;

  bool get isLoggingOut => _loggingOut;

  @override
  Future<AuthState> build() => _checkAuth();

  Future<AuthState> _checkAuth() async {
    final storage = ref.read(storageServiceProvider);
    // Read together: each secure-storage read is a separate platform call.
    final (token, cafeName, cafeId) =
        await (storage.getToken(), storage.getCafeName(), storage.getCafeId()).wait;
    if (token == null) return const AuthState.unauthenticated();
    return AuthState(status: AuthStatus.authenticated, cafeName: cafeName, cafeId: cafeId);
  }

  Future<void> login({required String phone, required String password}) async {
    // No state change to loading — router reacts to auth state, not loading state.
    // Button spinner is handled locally by the login screen.
    final api     = ref.read(apiServiceProvider);
    final data    = await api.login(phone: phone, password: password);
    ref.read(accountSuspendedProvider.notifier).state =
        data['account_status'] == 'suspended';
    ref.read(suspensionReasonProvider.notifier).state =
        data['account_status'] == 'suspended' ? ApiService.suspensionReason(data) : null;
    ref.read(supportDetailsProvider.notifier).state =
        (data['support'] as Map?)?.cast<String, dynamic>() ?? const {};
    final storage = ref.read(storageServiceProvider);
    await storage.saveAuth(
      token:    data['token'] as String,
      cafeId:   data['cafe_id'] as int,
      cafeName: data['cafe_name'] as String,
    );
    _invalidateCafeData();
    state = AsyncValue.data(AuthState(
      status:   AuthStatus.authenticated,
      cafeName: data['cafe_name'] as String,
      cafeId:   data['cafe_id'] as int,
    ));
    // On failure, DioException propagates to the caller — state stays unauthenticated.
  }

  Future<void> register({
    required String cafeName,
    required String managerName,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirm,
  }) async {
    final api  = ref.read(apiServiceProvider);
    final data = await api.register(
      cafeName:        cafeName,
      managerName:     managerName,
      email:           email,
      phone:           phone,
      password:        password,
      passwordConfirm: passwordConfirm,
    );
    final storage = ref.read(storageServiceProvider);
    await storage.saveAuth(
      token:    data['token'] as String,
      cafeId:   data['cafe_id'] as int,
      cafeName: data['cafe_name'] as String,
    );
    _invalidateCafeData();
    state = AsyncValue.data(AuthState(
      status:   AuthStatus.authenticated,
      cafeName: data['cafe_name'] as String,
      cafeId:   data['cafe_id'] as int,
    ));
    // On failure, DioException propagates to the caller — state stays unauthenticated.
  }

  Future<void> logout({bool cleanupPushDevice = false}) async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      // Publish unauthenticated immediately. Do not wait for storage or push
      // cleanup: otherwise mounted settings/QR providers keep retrying with a
      // deleted JWT and produce an endless stream of 401 requests.
      ref.read(accountSuspendedProvider.notifier).state = false;
      ref.read(suspensionReasonProvider.notifier).state = null;
      ref.read(supportDetailsProvider.notifier).state = const {};
      state = const AsyncValue.data(AuthState.unauthenticated());

      try {
        await ref.read(storageServiceProvider).clearAuth();
      } catch (_) {
        // The in-memory auth state is still cleared below.
      }

      // Push cleanup is best-effort and must not hold up navigation. It is
      // disabled by default because the account may already have been deleted.
      if (cleanupPushDevice) {
        try {
          await ref.read(cafePushNotificationProvider)
              .unregisterDevice()
              .timeout(const Duration(seconds: 3));
        } catch (_) {}
      }
    } finally {
      _loggingOut = false;
    }
  }

  /// Prevents Riverpod from showing the previous cafe when another owner logs in.
  void _invalidateCafeData() {
    ref.invalidate(profileProvider);
    ref.invalidate(settingsProvider);
    ref.invalidate(queueProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(qrCodeProvider);
    ref.invalidate(historyProvider);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
