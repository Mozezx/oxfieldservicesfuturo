// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'OX Inspector';

  @override
  String get navHome => 'Inicio';

  @override
  String get navMap => 'Mapa';

  @override
  String get navReviews => 'Revisiones';

  @override
  String get navNotifications => 'Notif.';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navActivePhases => 'En Curso';

  @override
  String get languageSelectorTitle => 'Idioma';

  @override
  String get themeToggleLight => 'Tema Claro';

  @override
  String get themeToggleDark => 'Tema Oscuro';

  @override
  String get loginTitle => 'Iniciar sesión';

  @override
  String get loginEmailLabel => 'Correo electrónico';

  @override
  String get loginPasswordLabel => 'Contraseña';

  @override
  String get loginButton => 'Iniciar sesión';

  @override
  String get logoutButton => 'Cerrar sesión';

  @override
  String get errorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get errorNoInternet => 'Sin conexión a internet.';

  @override
  String get errorNotFound => 'No encontrado.';

  @override
  String get errorUnauthorized => 'Acceso denegado.';

  @override
  String get errorServerError => 'Error del servidor. Inténtalo más tarde.';

  @override
  String get emptyStateNoReviews => 'Sin revisiones pendientes.';

  @override
  String get emptyStateNoNotifications => 'Sin notificaciones.';

  @override
  String get emptyStateNoActivePhases => 'Sin fases en ejecución actualmente.';

  @override
  String get emptyStateNoMapData => 'Sin datos de ubicación disponibles.';

  @override
  String get phaseStatusInProgress => 'En curso';

  @override
  String get phaseStatusCompleted => 'Completada';

  @override
  String get phaseStatusPending => 'Pendiente';

  @override
  String get activePhasesSectionTitle => 'Fases Activas';

  @override
  String get activePhasesMapTitle => 'Ubicación de Fases';

  @override
  String get reviewScreenTitle => 'Revisión de Fase';

  @override
  String get profileScreenTitle => 'Perfil';

  @override
  String get notificationsScreenTitle => 'Notificaciones';

  @override
  String get retry => 'Reintentar';

  @override
  String get markAllRead => 'Marcar todo como leído';

  @override
  String get qualityControl => 'Control de Calidad';

  @override
  String get pending => 'Pendientes';

  @override
  String get withGps => 'Con GPS';

  @override
  String get allReviewedMessage =>
      '¡Todas las fases revisadas!\nSin elementos pendientes por ahora.';

  @override
  String get awaitingReview => 'Esperando revisión';

  @override
  String seeAll(int count) {
    return 'Ver todas ($count)';
  }

  @override
  String get tabList => 'Lista';

  @override
  String get tabMap => 'Mapa';

  @override
  String get noLocationAvailable => 'Sin ubicación';

  @override
  String get startedAt => 'Inició';

  @override
  String get worker => 'Trabajador';

  @override
  String get phase => 'Fase';

  @override
  String get project => 'Proyecto';

  @override
  String get summary => 'Resumen';

  @override
  String get pendingReviews => 'Revisiones Pendientes';

  @override
  String get noPhaseGps => 'Ninguna fase tiene coordenadas GPS';

  @override
  String get cancel => 'Cancelar';

  @override
  String get approve => 'Aprobar';

  @override
  String get reject => 'Rechazar';

  @override
  String get approvePhaseTitle => '¿Aprobar fase?';

  @override
  String get rejectPhaseTitle => '¿Rechazar fase?';

  @override
  String get approvePhaseConfirm =>
      'La fase se marcará como completada y se notificará al trabajador.';

  @override
  String get rejectPhaseConfirm =>
      'La fase se devolverá al trabajador para que la corrija con su comentario.';

  @override
  String get rejectCommentRequired =>
      'Escriba el motivo del rechazo antes de continuar.';

  @override
  String get approvedSuccess => '¡Fase aprobada con éxito!';

  @override
  String get rejectedSuccess => 'Fase devuelta para corrección.';

  @override
  String get inspectorCommentTitle => 'Comentario del inspector';

  @override
  String get commentNote =>
      'Opcional para aprobación · Obligatorio para rechazo';

  @override
  String get commentHint =>
      'Describa lo que observó o el motivo del rechazo...';

  @override
  String get noReviewsWaiting => 'Ninguna fase pendiente de revisión';

  @override
  String evidences(int count) {
    return '$count evidencia(s)';
  }

  @override
  String get inspectPhase => 'Inspeccionar fase';

  @override
  String get mapTitle => 'Mapa de Obras';

  @override
  String get projectsInExecution => 'Proyectos en ejecución';

  @override
  String get seeActivePhases => 'Ver fases activas';
}
