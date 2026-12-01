import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True while the server reports the signed-in account as suspended.
final accountSuspendedProvider = StateProvider<bool>((ref) => false);
final suspensionReasonProvider = StateProvider<String?>((ref) => null);
final supportDetailsProvider = StateProvider<Map<String, dynamic>>((ref) => const {});
