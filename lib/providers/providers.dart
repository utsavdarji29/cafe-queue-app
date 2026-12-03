import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'account_status_provider.dart';
import 'auth_provider.dart';

final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

final apiServiceProvider = Provider<ApiService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return ApiService(
    storage,
    onUnauthorized: () {
      final auth = ref.read(authProvider.notifier);
      // A 401 means the token is already invalid (for example after account
      // deletion). Do not make another authenticated push-revoke request.
      if (!auth.isLoggingOut) auth.logout(cleanupPushDevice: false);
    },
    onSuspensionChanged: (suspended, reason, support) {
      ref.read(suspensionReasonProvider.notifier).state = reason;
      // Keep the login's contacts unless the block answer brings newer ones.
      if (support.isNotEmpty) ref.read(supportDetailsProvider.notifier).state = support;
      ref.read(accountSuspendedProvider.notifier).state = suspended;
    },
  );
});
