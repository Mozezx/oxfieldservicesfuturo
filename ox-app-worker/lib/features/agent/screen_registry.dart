/// Mapeia a rota atual (GoRouter URI) para a tela em código (widget + ficheiro),
/// para que cada feedback diga exatamente onde olhar no repositório.
///
/// Mantém este mapa alinhado com `lib/core/router/app_router.dart`. Padrões com
/// `:param` casam qualquer segmento (ex.: `/jobs/:id` casa `/jobs/123`).
class ScreenInfo {
  const ScreenInfo(this.widget, this.file);

  /// Nome da classe do widget (ex.: `ProjectOverviewScreen`).
  final String widget;

  /// Caminho do ficheiro a partir da raiz do app (ex.:
  /// `ox-app-worker/lib/features/projects/project_overview_screen.dart`).
  final String file;

  /// Rótulo compacto e legível para humanos + IA: `Widget (caminho)`.
  String get label => '$widget ($file)';
}

const String _base = 'ox-app-worker/lib/features';

/// Ordenado: padrões mais específicos (mais segmentos) primeiro, por segurança.
const Map<String, ScreenInfo> _routes = {
  '/splash': ScreenInfo('SplashScreen', '$_base/splash/splash_screen.dart'),
  '/onboarding':
      ScreenInfo('OnboardingScreen', '$_base/onboarding/onboarding_screen.dart'),
  '/login': ScreenInfo('LoginScreen', '$_base/auth/login_screen.dart'),
  '/forgot-password':
      ScreenInfo('ForgotPasswordScreen', '$_base/auth/forgot_password_screen.dart'),
  '/reset-password':
      ScreenInfo('ResetPasswordScreen', '$_base/auth/reset_password_screen.dart'),
  '/home': ScreenInfo('HomeTab', '$_base/home/home_tab.dart'),
  '/projects': ScreenInfo('ProjectsTab', '$_base/projects/projects_tab.dart'),
  '/tools':
      ScreenInfo('WorkersShoppingScreen', '$_base/shopping/workers_shopping_screen.dart'),
  '/profile':
      ScreenInfo('WorkerProfileScreen', '$_base/profile/worker_profile_screen.dart'),
  '/notifications':
      ScreenInfo('NotificationsScreen', '$_base/notifications/notifications_screen.dart'),
  '/worker-map':
      ScreenInfo('WorkerProjectsMapScreen', '$_base/map/worker_projects_map_screen.dart'),
  '/jobs/:id':
      ScreenInfo('ProjectOverviewScreen', '$_base/projects/project_overview_screen.dart'),
  '/execution/project/:projectId':
      ScreenInfo('ProjectDirectWorkScreen', '$_base/execution/project_direct_work_screen.dart'),
  '/execution/evidence/:id':
      ScreenInfo('EvidenceCommentsScreen', '$_base/execution/evidence_comments_screen.dart'),
  '/execution/:phaseId':
      ScreenInfo('PhaseExecutionScreen', '$_base/execution/phase_execution_screen.dart'),
  '/payments':
      ScreenInfo('PaymentsHistoryScreen', '$_base/payments/payments_history_screen.dart'),
  '/sync': ScreenInfo('OutboxTrayScreen', '$_base/execution/outbox_tray_screen.dart'),
  '/camera/session': ScreenInfo('CameraScreen', '$_base/camera/camera_screen.dart'),
  '/camera':
      ScreenInfo('ChooseProjectForCameraScreen', '$_base/camera/choose_project_for_camera_screen.dart'),
};

/// Resolve a tela em código para uma URI de rota (ex.: `/jobs/123?tab=x`).
/// Devolve `null` quando a rota é desconhecida (ex.: vazia ou não mapeada).
ScreenInfo? screenForRoute(String? uri) {
  if (uri == null || uri.isEmpty) return null;
  final path = Uri.tryParse(uri)?.path ?? uri;
  final segs = path.split('/').where((s) => s.isNotEmpty).toList();
  for (final entry in _routes.entries) {
    final pat = entry.key.split('/').where((s) => s.isNotEmpty).toList();
    if (pat.length != segs.length) continue;
    var ok = true;
    for (var i = 0; i < segs.length; i++) {
      if (pat[i].startsWith(':')) continue; // parâmetro: casa qualquer segmento
      if (pat[i] != segs[i]) {
        ok = false;
        break;
      }
    }
    if (ok) return entry.value;
  }
  return null;
}
