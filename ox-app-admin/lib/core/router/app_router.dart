import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/login_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/matching/matching_screen.dart';
import '../../features/notifications/notifications_screens.dart';
import '../../features/payments/payments_screen.dart';
import '../../features/projects/projects_screens.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/skills/skills_screen.dart';
import '../../features/tools/tools_screens.dart';
import '../../features/crews/crews_screen.dart';
import '../../features/workers/workers_screens.dart';
import '../auth/auth_provider.dart';
import 'admin_shell.dart';

final _publicRoutes = {'/login'};

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: GoRouterRefreshStream(
      Supabase.instance.client.auth.onAuthStateChange,
    ),
    redirect: (context, state) async {
      final isAuth = Supabase.instance.client.auth.currentSession != null;
      final location = state.matchedLocation;

      if (!isAuth && !_publicRoutes.contains(location)) return '/login';
      if (isAuth && location == '/login') return '/dashboard';
      if (isAuth) {
        final isAdmin = await ref.read(authProvider).ensureAdminSession();
        if (!isAdmin) {
          await Supabase.instance.client.auth.signOut();
          return '/login';
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AdminShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen())]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/projects',
                builder: (_, __) => const ProjectsListScreen(),
                routes: [
                  GoRoute(path: 'new', builder: (_, __) => const ProjectCreateScreen()),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => ProjectDetailScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workers',
                builder: (_, __) => const WorkersListScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => WorkerDetailScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/crews', builder: (_, __) => const CrewsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tools',
                builder: (_, __) => const ToolsListScreen(),
                routes: [
                  GoRoute(path: 'new', builder: (_, __) => const ToolFormScreen()),
                  GoRoute(path: ':id', builder: (_, s) => ToolFormScreen(id: s.pathParameters['id']!)),
                  GoRoute(path: 'categories', builder: (_, __) => const ToolCategoriesScreen()),
                  GoRoute(path: 'checkouts', builder: (_, __) => const ToolCheckoutsScreen()),
                ],
              ),
            ],
          ),
          StatefulShellBranch(routes: [GoRoute(path: '/payments', builder: (_, __) => const PaymentsListScreen())]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (_, __) => const NotificationsScreen(),
                routes: [
                  GoRoute(path: 'send', builder: (_, __) => const SendNotificationScreen()),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
              GoRoute(path: '/skills', builder: (_, __) => const SkillsScreen()),
            ],
          ),
        ],
      ),
      GoRoute(path: '/matching/:projectId', builder: (_, s) => MatchingScreen(projectId: s.pathParameters['projectId']!)),
    ],
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _sub = stream.listen((_) => notifyListeners());
  }

  late final dynamic _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
