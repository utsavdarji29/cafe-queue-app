import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/notifications/owner_notifications_screen.dart';
import '../screens/queue/today_queue_screen.dart';
import '../screens/queue/add_customer_screen.dart';
import '../screens/queue/queue_detail_screen.dart';
import '../screens/queue/queue_history_screen.dart';
import '../screens/qr_code/qr_code_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/change_password_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      if (authAsync.isLoading) return '/splash';

      final authState  = authAsync.valueOrNull;
      final isAuth     = authState?.status == AuthStatus.authenticated;
      final onSplash   = state.matchedLocation == '/splash';
      final onAuthPage = ['/login', '/register', '/forgot-password'].contains(state.matchedLocation);

      // SplashScreen handles its own timed navigation — don't auto-redirect
      if (onSplash) return null;
      if (!isAuth && !onAuthPage) return '/login';
      if (isAuth  &&  onAuthPage) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash',    builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login',           builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register',        builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen()),
      GoRoute(path: '/notifications', builder: (_, _) => const OwnerNotificationsScreen()),
      GoRoute(path: '/queue',     builder: (_, _) => const TodayQueueScreen()),
      GoRoute(path: '/queue/add',     builder: (_, _) => const AddCustomerScreen()),
      GoRoute(path: '/queue/history', builder: (_, _) => const QueueHistoryScreen()),
      GoRoute(
        path: '/queue/:id',
        builder: (_, state) => QueueDetailScreen(
          entryId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(path: '/qr-code',         builder: (_, _) => const QrCodeScreen()),
      GoRoute(path: '/settings',        builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/profile',         builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/change-password', builder: (_, _) => const ChangePasswordScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri}')),
    ),
  );
});
