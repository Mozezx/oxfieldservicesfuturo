// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'OX Admin';

  @override
  String get navDashboard => 'Panel';

  @override
  String get navProjects => 'Proyectos';

  @override
  String get navWorkers => 'Trabajadores';

  @override
  String get navCrews => 'Equipos';

  @override
  String get navPayments => 'Pagos';

  @override
  String get navSettings => 'Configuracion';

  @override
  String get loginTitle => 'OX Admin';

  @override
  String get loginSubtitle => 'Accede a tu panel administrativo';

  @override
  String get email => 'Correo';

  @override
  String get password => 'Contrasena';

  @override
  String get signIn => 'Entrar';

  @override
  String errorAdminSessionValidation(Object code) {
    return 'No se pudo validar la sesion admin ($code).';
  }

  @override
  String get errorNoAdminPermission => 'Tu cuenta no tiene permisos de admin.';

  @override
  String get errorRequiredEmail => 'Ingresa el correo';

  @override
  String get errorInvalidEmail => 'Correo invalido';

  @override
  String get errorRequiredPassword => 'Ingresa la contrasena';

  @override
  String get errorShortPassword => 'Contrasena muy corta';

  @override
  String get settingsTitle => 'Configuracion';

  @override
  String get language => 'Idioma';

  @override
  String get selectLanguage => 'Selecciona el idioma de la app';

  @override
  String get dashboardSummary => 'Resumen';

  @override
  String get dashboardWorkersActive => 'Workers activos';

  @override
  String get dashboardPendingPayments => 'Pagos pendientes';

  @override
  String get dashboardUnread => 'No leidas';

  @override
  String get dashboardQuickAccess => 'Acceso rapido';

  @override
  String get dashboardNewProject => 'Nuevo proyecto';

  @override
  String get dashboardSendNotification => 'Enviar notificacion';

  @override
  String get dashboardRecentProjects => 'Proyectos recientes';

  @override
  String errorLoadProjects(Object error) {
    return 'Error al cargar proyectos: $error';
  }

  @override
  String get noRecentProjects => 'Sin proyectos recientes.';

  @override
  String get projectsTitle => 'Proyectos';

  @override
  String get search => 'Buscar';

  @override
  String get projectsSearchHint => 'Por titulo, id o ubicacion';

  @override
  String statusLabel(Object status) {
    return 'Estado: $status';
  }

  @override
  String get quickActions => 'Acciones rapidas';

  @override
  String get inviteClient => 'Invitar cliente';

  @override
  String get projectTitleFallback => 'Proyecto';

  @override
  String errorLoadProject(Object error) {
    return 'Error al cargar proyecto: $error';
  }

  @override
  String get newProject => 'Nuevo Proyecto';

  @override
  String get stepClient => 'Cliente';

  @override
  String get stepProject => 'Proyecto';

  @override
  String get stepPhases => 'Fases';

  @override
  String get stepReview => 'Revision';

  @override
  String get clientLabel => 'Cliente';

  @override
  String get unregistered => 'No registrado';

  @override
  String get clientName => 'Nombre del cliente';

  @override
  String get clientPhone => 'Telefono del cliente';

  @override
  String clientResolved(Object name, Object kind) {
    return 'Cliente: $name ($kind)';
  }

  @override
  String get kindNew => 'nuevo';

  @override
  String get kindExisting => 'existente';

  @override
  String get searching => 'Buscando...';

  @override
  String get searchClient => 'Buscar cliente';

  @override
  String get title => 'Titulo';

  @override
  String get location => 'Ubicacion';

  @override
  String get budget => 'Presupuesto';

  @override
  String get deadline => 'Plazo';

  @override
  String get back => 'Volver';

  @override
  String get next => 'Siguiente';

  @override
  String get phaseName => 'Nombre de la fase';

  @override
  String get amount => 'Monto';

  @override
  String phasesTotalDiffers(Object phasesTotal, Object budget) {
    return 'El total de fases ($phasesTotal) difiere del presupuesto ($budget).';
  }

  @override
  String get addPhase => 'Agregar fase';

  @override
  String get review => 'Revision';

  @override
  String get phases => 'Fases';

  @override
  String get createAndSubmit => 'Crear y enviar';

  @override
  String get disabledSaveDraft => 'Desactivado = Guardar borrador';

  @override
  String get creating => 'Creando...';

  @override
  String get createSubmit => 'Crear y enviar';

  @override
  String get saveDraft => 'Guardar borrador';

  @override
  String errorLookupClient(Object error) {
    return 'Error al buscar/crear cliente: $error';
  }

  @override
  String get workersTitle => 'Trabajadores';

  @override
  String get workersSearchHint => 'Nombre, id o skill';

  @override
  String get all => 'Todos';

  @override
  String get available => 'Disponibles';

  @override
  String get unavailable => 'No disponibles';

  @override
  String get workerAvailableShort => 'Disponible';

  @override
  String get workerUnavailableShort => 'No disponible';

  @override
  String ratingLabel(Object rating) {
    return 'Rating $rating';
  }

  @override
  String errorLoadWorkers(Object error) {
    return 'Error al cargar workers: $error';
  }

  @override
  String ratingDetail(Object rating) {
    return 'Rating: $rating';
  }

  @override
  String availabilityDetail(Object value) {
    return 'Disponibilidad: $value';
  }

  @override
  String skillsDetail(Object value) {
    return 'Skills: $value';
  }

  @override
  String get noSkills => 'Sin skills';

  @override
  String errorGeneric(Object error) {
    return 'Error: $error';
  }

  @override
  String get errorOffline =>
      'Sin internet. Verifica tu conexión e inténtalo de nuevo.';

  @override
  String get errorTimeout => 'La conexión tardó demasiado. Inténtalo de nuevo.';

  @override
  String get errorServerUnavailable =>
      'Servicio temporalmente no disponible. Inténtalo de nuevo.';

  @override
  String get errorApiFailed =>
      'No pudimos completar esta acción ahora. Inténtalo de nuevo.';

  @override
  String get errorUnauthorized => 'Tu sesión expiró. Inicia sesión nuevamente.';

  @override
  String get errorForbidden => 'No tienes permiso para realizar esta acción.';

  @override
  String get errorNotFound => 'No encontramos el recurso solicitado.';

  @override
  String get errorTryAgain => 'Intentar de nuevo';

  @override
  String get paymentsTitle => 'Pagos';

  @override
  String get paymentsSearchHint => 'Proyecto o id';

  @override
  String get untitledProject => 'Proyecto sin titulo';

  @override
  String errorLoadPayments(Object error) {
    return 'Error al cargar pagos: $error';
  }

  @override
  String get notificationsTitle => 'Notificaciones';

  @override
  String unreadCount(Object count) {
    return 'No leidas: $count';
  }

  @override
  String get markAllRead => 'Marcar todas como leidas';

  @override
  String get markRead => 'Marcar leida';

  @override
  String errorLoadNotifications(Object error) {
    return 'Error al cargar notificaciones: $error';
  }

  @override
  String get sendNotificationTitle => 'Enviar Notificacion';

  @override
  String get byRole => 'Por rol';

  @override
  String get byUser => 'Por usuario';

  @override
  String get role => 'Rol';

  @override
  String get allWorkers => 'Todos los workers';

  @override
  String get allClients => 'Todos los clients';

  @override
  String get allAdmins => 'Todos los admins';

  @override
  String get userEmail => 'Correo del usuario';

  @override
  String get notificationType => 'Tipo (NotificationType)';

  @override
  String get messageTitle => 'Titulo';

  @override
  String get messageBody => 'Mensaje';

  @override
  String get sending => 'Enviando...';

  @override
  String get send => 'Enviar';

  @override
  String matchingTitle(Object projectId) {
    return 'Matching #$projectId';
  }

  @override
  String get assign => 'Asignar';

  @override
  String errorLoadMatching(Object error) {
    return 'Error al cargar matching: $error';
  }

  @override
  String get toolsTitle => 'Herramientas';

  @override
  String get noCategory => 'Sin categoria';

  @override
  String errorLoadTools(Object error) {
    return 'Error al cargar tools: $error';
  }

  @override
  String get newTool => 'Nueva Tool';

  @override
  String editTool(Object id) {
    return 'Editar Tool #$id';
  }

  @override
  String get toolFormDescription =>
      'Formulario con nombre, categoria y carga de imagen.';

  @override
  String get categoriesTitle => 'Categorias';

  @override
  String get categoriesDescription =>
      'CRUD inline de categorias de herramientas.';

  @override
  String get checkoutsTitle => 'Checkouts';

  @override
  String get checkoutsDescription => 'Herramientas actualmente con workers.';

  @override
  String get skillsTitle => 'Skills';

  @override
  String errorLoadSkills(Object error) {
    return 'Error al cargar skills: $error';
  }

  @override
  String get matchingCurrentTeam => 'Equipo actual';

  @override
  String get matchingAddWorker => 'Anadir worker';

  @override
  String get matchingRemove => 'Quitar';

  @override
  String get matchingRoleLead => 'Lead worker';

  @override
  String get matchingRoleField => 'Field worker';

  @override
  String get matchingRoleSupervisor => 'Supervisor';

  @override
  String get matchingChooseRole => 'Rol';

  @override
  String get matchingConfirmAssign => 'Confirmar';

  @override
  String get matchingTeamLocked =>
      'No se puede cambiar el equipo: ya hay una fase en curso o completada.';

  @override
  String get matchingClosedProject =>
      'Proyecto cerrado; no se pueden cambiar asignaciones.';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get workerVisibilityTitle => 'Visibilidad de proyectos';

  @override
  String get workerVisibilityStandard =>
      'Standard — ve todos los proyectos disponibles';

  @override
  String get workerVisibilityRestricted =>
      'Restricted — solo proyectos asignados';

  @override
  String dashboardProjectsNoWorkers(Object count) {
    return '$count proyectos activos sin workers asignados';
  }

  @override
  String workerActiveProjectsCount(Object count) {
    return '$count proyectos';
  }

  @override
  String get projectsFilterNoWorkers => 'Sin workers';

  @override
  String get crewsTitle => 'Equipos';

  @override
  String get crewsNameLabel => 'Nombre';

  @override
  String get crewsDescriptionLabel => 'Descripcion (opcional)';

  @override
  String get crewsNewTeam => 'Nuevo equipo';

  @override
  String get crewsDeleteTeam => 'Eliminar equipo';

  @override
  String crewsDeleteConfirm(Object name) {
    return 'Eliminar el equipo \"$name\"? No se puede deshacer.';
  }

  @override
  String get crewsEmpty => 'No hay equipos. Crea uno para agrupar workers.';

  @override
  String errorLoadCrews(Object error) {
    return 'Error al cargar equipos: $error';
  }

  @override
  String get crewsMembersSection => 'Miembros';

  @override
  String get crewsAddMember => 'Anadir miembro';

  @override
  String get crewsNoMembers => 'Sin miembros en este equipo.';

  @override
  String crewsMemberCount(Object count) {
    return '$count miembros';
  }

  @override
  String get crewsNoWorkersToAdd => 'No hay workers disponibles para anadir.';

  @override
  String get matchingTabIndividual => 'Worker individual';

  @override
  String get matchingTabCrew => 'Equipo';

  @override
  String get matchingRoleForAll => 'Rol para todos';

  @override
  String matchingCrewAssignResult(int assigned, int dup, int unavail) {
    return 'Asignados: $assigned. Omitidos (ya en proyecto): $dup. Omitidos (no disponibles): $unavail.';
  }

  @override
  String get matchingCrewEmptyHint => 'Crea equipos en la pestana Equipos.';
}
