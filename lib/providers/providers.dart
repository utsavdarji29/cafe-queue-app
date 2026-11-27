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
    onUnauthorized: () => ref.read(authProvider.notifier).logout(),
    onSuspensionChanged: (suspended, reason) {
      ref.read(suspensionReasonProvider.notifier).state = reason;
      ref.read(accountSuspendedProvider.notifier).state = suspended;
    },
  );
});
