import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/token_storage.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/reset_password_screen.dart';
import '../../features/home/home_tab.dart';
import '../../features/projects/projects_tab.dart';
import '../../features/projects/project_overview_screen.dart';
import '../../features/execution/phase_execution_screen.dart';
import '../../features/execution/project_direct_work_screen.dart';
import '../../features/execution/evidence_comments_screen.dart';
import '../../features/execution/execution_provider.dart';
import '../../features/execution/outbox_tray_screen.dart';
import '../../features/payments/payments_history_screen.dart';
import '../../features/profile/worker_profile_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/tools/tools_screen.dart';
import '../../features/tools/tool_detail_screen.dart';
import '../../features/camera/camera_screen.dart';
import '../../features/camera/choose_project_for_camera_screen.dart';
import '../../features/map/worker_projects_map_screen.dart';
import 'main_shell.dart';

/// Slide-from-right transition for detail screens.
CustomTransitionPage<T> _slidePage<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (_, animation, secondaryAnimation, child) {
      final slide = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final fade = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
        ),
      );
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(position: slide, child: child),
      );
    },
  );
}

final _publicRoutes = {
  '/splash',
  '/onboarding',
  '/login',
  '/forgot-password',
  '/reset-password',
};

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) async {
      final isAuth = Supabase.instance.client.auth.currentSession != null;
      final location = state.matchedLocation;

      if (location == '/splash') return null;

      if (!isAuth && !_publicRoutes.contains(location)) {
        final onboarded = await TokenStorage.isOnboarded();
        return onboarded ? '/login' : '/onboarding';
      }

      if (isAuth && (location == '/login' || location == '/onboarding')) {
        return '/home';
      }

      return null;
    },
    refreshListenable: GoRouterRefreshStream(
      Supabase.instance.client.auth.onAuthStateChange,
    ),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),

      // Shell — 4 branches: Home, Projects, Tools, Profile
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeTab(),
              ),
            ],
          ),
          // Branch 1: Projects
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/projects',
                builder: (context, state) => const ProjectsTab(),
              ),
            ],
          ),
          // Branch 2: Tools (request / return inventory)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tools',
                builder: (context, state) => const ToolsScreen(),
                routes: [
                  GoRoute(
                    path: ':toolId',
                    builder: (context, state) => ToolDetailScreen(
                      toolId: state.pathParameters['toolId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Branch 3: Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const WorkerProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => _slidePage(
          context: context,
          state: state,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: '/worker-map',
        pageBuilder: (context, state) => _slidePage(
          context: context,
          state: state,
          child: const WorkerProjectsMapScreen(),
        ),
      ),

      // Full-screen detail routes (no shell/bottom nav) — slide transition
      GoRoute(
        path: '/jobs/:id',
        pageBuilder: (context, state) => _slidePage(
          context: context,
          state: state,
          child: ProjectOverviewScreen(projectId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/execution/:phaseId',
        pageBuilder: (context, state) => _slidePage(
          context: context,
          state: state,
          child: PhaseExecutionScreen(
            phaseId: state.pathParameters['phaseId'],
          ),
        ),
      ),
      GoRoute(
        path: '/execution/project/:projectId',
        pageBuilder: (context, state) => _slidePage(
          context: context,
          state: state,
          child: ProjectDirectWorkScreen(
            projectId: state.pathParameters['projectId']!,
          ),
        ),
      ),
      GoRoute(
        path: '/execution/evidence/:id',
        pageBuilder: (context, state) {
          final lat = state.uri.queryParameters['lat'];
          final lng = state.uri.queryParameters['lng'];
          final projectId = state.uri.queryParameters['projectId'];
          return _slidePage(
            context: context,
            state: state,
            child: EvidenceCommentsScreen(
              evidence: EvidenceModel(
                id: state.pathParameters['id']!,
                url: state.uri.queryParameters['url'] ?? '',
                type: state.uri.queryParameters['type'] ?? 'image/jpeg',
                aiCaption: state.uri.queryParameters['aiCaption'],
                latitude: lat != null ? double.tryParse(lat) : null,
                longitude: lng != null ? double.tryParse(lng) : null,
              ),
              projectId: projectId,
            ),
          );
        },
      ),
      GoRoute(
        path: '/payments',
        pageBuilder: (context, state) => _slidePage(
          context: context,
          state: state,
          child: const PaymentsHistoryScreen(),
        ),
      ),
      GoRoute(
        path: '/sync',
        builder: (context, state) => const OutboxTrayScreen(),
      ),
      GoRoute(
        path: '/camera/session',
        pageBuilder: (context, state) {
          final extra = state.extra;
          String? projectId;
          String? phaseId;
          if (extra is CameraSessionArgs) {
            projectId = extra.projectId;
            phaseId = extra.phaseId;
          } else if (extra is String) {
            projectId = extra;
          }
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: CameraScreen(
              selectedProjectId: projectId,
              selectedPhaseId: phaseId,
            ),
            transitionDuration: const Duration(milliseconds: 320),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      ),
      GoRoute(
        path: '/camera',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const ChooseProjectForCameraScreen(),
          transitionDuration: const Duration(milliseconds: 320),
          transitionsBuilder: (_, animation, __, child) => FadeTransition(
            opacity: animation,
            child: child,
          ),
        ),
      ),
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
