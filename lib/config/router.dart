import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/widgets/live_refresh.dart';
import '../screens/widgets/shared.dart';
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
  // One router for the whole session: a login or logout re-runs the redirect instead of building a
  // new router (which rebuilt every open screen).
  final authChanges = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => authChanges.value++);

  // Start on the right page when auth is already known; otherwise the splash decides.
  final currentAuth = ref.read(authProvider).valueOrNull;
  final initialLocation = currentAuth == null
      ? '/splash'
      : currentAuth.status == AuthStatus.authenticated
          ? '/dashboard'
          : '/login';

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: authChanges,
    observers: [appRouteObserver],
    redirect: (context, state) {
      final authAsync = ref.read(authProvider);
      // Only the first load waits on the splash; a later reload (e.g. logout) keeps the current page.
      if (authAsync.isLoading && !authAsync.hasValue) return '/splash';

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
      // Bottom-menu tabs switch instantly. The default page animation slides the whole screen
      // in from the side, which showed a gap beside the top bar while moving between tabs.
      GoRoute(path: '/dashboard', pageBuilder: (_, state) => _buildTabPage(state, const DashboardScreen())),
      GoRoute(path: '/notifications', builder: (_, _) => const OwnerNotificationsScreen()),
      GoRoute(path: '/queue',     pageBuilder: (_, state) => _buildTabPage(state, const TodayQueueScreen())),
      GoRoute(path: '/queue/add',     builder: (_, _) => const AddCustomerScreen()),
      GoRoute(path: '/queue/history', builder: (_, _) => const QueueHistoryScreen()),
      GoRoute(
        path: '/queue/:id',
        builder: (_, state) => QueueDetailScreen(
          entryId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(path: '/qr-code',         pageBuilder: (_, state) => _buildTabPage(state, const QrCodeScreen())),
      GoRoute(path: '/settings',        builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/profile',         pageBuilder: (_, state) => _buildTabPage(state, const ProfileScreen())),
      GoRoute(path: '/change-password', builder: (_, _) => const ChangePasswordScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri}')),
    ),
  );
  AppSnackBar.attachRouter(router);
  ref.onDispose(() {
    router.dispose();
    authChanges.dispose();
  });
  return router;
});

/// A bottom-menu tab page with no slide animation, so switching tabs never shows a gap at the edge.
Page<void> _buildTabPage(GoRouterState state, Widget child) => NoTransitionPage<void>(key: state.pageKey, child: child);
