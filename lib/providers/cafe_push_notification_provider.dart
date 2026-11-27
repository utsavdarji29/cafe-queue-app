import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/cafe_push_notification_service.dart';
import 'providers.dart';

final cafePushNotificationProvider = Provider<CafePushNotificationService>(
  (ref) => CafePushNotificationService(ref.watch(apiServiceProvider)),
);
