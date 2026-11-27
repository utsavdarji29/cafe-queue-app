import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/owner_notification.dart';
import 'auth_provider.dart';
import 'providers.dart';

final ownerUnreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  if (ref.watch(authProvider).valueOrNull?.status != AuthStatus.authenticated) {
    return 0;
  }
  return ref.watch(apiServiceProvider).countUnreadOwnerNotifications();
});

final ownerNotificationsProvider = FutureProvider.autoDispose
    .family<OwnerNotificationPage, int?>((ref, cursor) async {
      if (ref.watch(authProvider).valueOrNull?.status !=
          AuthStatus.authenticated) {
        return (items: <OwnerNotification>[], nextCursor: null);
      }
      return ref
          .watch(apiServiceProvider)
          .listOwnerNotifications(before: cursor);
    });
