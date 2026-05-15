import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_colors.dart';
import 'main_shell.dart';
import '../../features/auth/login_screen.dart';
import '../../features/home/home_tab.dart';
import '../../features/map/inspector_map_screen.dart';
import '../../features/reviews/pending_reviews_tab.dart';
import '../../features/reviews/phase_review_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/profile/inspector_profile_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isAuth = session != null;
      final isLoginRoute = state.matchedLocation == '/login';

      if (!isAuth && !isLoginRoute) return '/login';
      if (isAuth && isLoginRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainShell(navigationShell: shell),
        branches: [
          // 0 — Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, __) => const HomeTab(),
              ),
            ],
          ),
          // 1 — Mapa
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (_, __) => const InspectorMapScreen(),
              ),
            ],
          ),
          // 2 — Revisões
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reviews',
                builder: (_, __) => const PendingReviewsTab(),
                routes: [
                  GoRoute(
                    path: ':phaseId',
                    builder: (_, state) => PhaseReviewScreen(
                      phaseId: state.pathParameters['phaseId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          // 3 — Notificações
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (_, __) => const NotificationsScreen(),
              ),
            ],
          ),
          // 4 — Perfil
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, __) => const InspectorProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
