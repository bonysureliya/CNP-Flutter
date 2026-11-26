import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/auth_controller.dart';
import 'screens/change_password_screen.dart';
import 'screens/critical_alert_screen.dart';
import 'screens/homes_screen.dart';
import 'screens/login_screen.dart';
import 'screens/notification_detail_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/set_password_screen.dart';
import 'screens/settings_screen.dart';
import 'services.dart';
import 'widgets/nav_shell.dart';

final _rootKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/notifications',
  refreshListenable: authController,
  redirect: (context, state) {
    final loc = state.matchedLocation;
    switch (authController.status) {
      case AuthStatus.loading:
        return loc == '/splash' ? null : '/splash';
      case AuthStatus.signedOut:
        return loc == '/login' ? null : '/login';
      case AuthStatus.signedIn when authController.mustChangePassword:
        return loc == '/set-password' ? null : '/set-password';
      case AuthStatus.signedIn:
        return const {'/splash', '/login', '/set-password'}.contains(loc) ? '/notifications' : null;
    }
  },
  routes: [
    GoRoute(
      path: '/splash',
      builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator(strokeWidth: 2.5))),
    ),
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/set-password', builder: (_, _) => const SetPasswordScreen()),

    // The three tabs behind the floating navigation bar. Each keeps its own scroll position.
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => NavShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, _) => const NotificationsScreen(),
            routes: [
              // Pushed over the whole app (no navigation bar).
              GoRoute(
                path: ':id',
                parentNavigatorKey: _rootKey,
                builder: (_, state) => NotificationDetailScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/homes', builder: (_, _) => const HomesScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/settings',
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'change-password',
                parentNavigatorKey: _rootKey,
                builder: (_, _) => const ChangePasswordScreen(),
              ),
            ],
          ),
        ]),
      ],
    ),

    // Full-screen takeover for an unacknowledged critical alert.
    GoRoute(
      path: '/alert/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => MaterialPage(
        key: state.pageKey,
        fullscreenDialog: true,
        child: CriticalAlertScreen(id: state.pathParameters['id']!),
      ),
    ),
  ],
);
