import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'config/app_theme.dart';
import 'config/router.dart';
import 'screens/account/account_suspension_guard.dart';
import 'screens/notifications/cafe_push_notification_bridge.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  // Manrope ships in assets/fonts; never download it at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  // Draw under a transparent status bar, so each page's own background (oat or the dark hero)
  // reaches the top edge; pages set light or dark status icons themselves.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  ));
  runApp(const ProviderScope(child: CafeQueueApp()));
}

class CafeQueueApp extends ConsumerStatefulWidget {
  const CafeQueueApp({super.key});

  @override
  ConsumerState<CafeQueueApp> createState() => _CafeQueueAppState();
}

class _CafeQueueAppState extends ConsumerState<CafeQueueApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'QueueEasy',
      theme: AppTheme.theme,
      routerConfig: router,
      scaffoldMessengerKey: _messengerKey,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => CafePushNotificationBridge(
        messengerKey: _messengerKey,
        child: AccountSuspensionGuard(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
