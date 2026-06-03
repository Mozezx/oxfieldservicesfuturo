// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get agentTitle => 'Asistente OX';

  @override
  String get agentSubtitle => 'Ayuda de campo';

  @override
  String get agentNewChat => 'Nueva conversación';

  @override
  String get agentHistory => 'Historial';

  @override
  String get agentClose => 'Cerrar';

  @override
  String get agentEmptyTitle => '¡Hola! ¿En qué te ayudo?';

  @override
  String get agentEmptyHint => 'Pregunta por tus trabajos, horario o pagos.';

  @override
  String get agentSuggestion1 => '¿Qué trabajos tengo asignados?';

  @override
  String get agentSuggestion2 => '¿Cuál es mi horario de hoy?';

  @override
  String get agentSuggestion3 => '¿Cuánto cobré este mes?';

  @override
  String agentUsingTool(String tool) {
    return 'Consultando $tool…';
  }

  @override
  String get agentThinking => 'Pensando…';

  @override
  String get agentLoadingThreads => 'Cargando conversaciones…';

  @override
  String get agentNoThreads => 'Aún no tienes conversaciones.';

  @override
  String get agentConfirmLabel => 'Confirmar acción';

  @override
  String get agentConfirmGeneric => '¿Confirmas esta acción?';

  @override
  String get agentConfirm => 'Confirmar';

  @override
  String get agentCancel => 'Cancelar';

  @override
  String get agentPlaceholder => 'Escribe un mensaje…';

  @override
  String get agentPlaceholderPending => 'Confirma la acción de arriba…';

  @override
  String get agentMicRecording => 'Grabando… toca para parar';

  @override
  String get agentFeedbackTooltip => 'Enviar feedback (dibujar en pantalla)';

  @override
  String get agentAttach => 'Adjuntar imagen';

  @override
  String get agentMicStart => 'Grabar voz';

  @override
  String get agentMicStop => 'Detener grabación';

  @override
  String get agentAttachError => 'No se pudo subir la imagen.';

  @override
  String get agentMicError => 'Falló la transcripción.';

  @override
  String get agentMicDenied => 'Permite el micrófono para usar la voz.';

  @override
  String get feedbackDrawHint => 'Dibuja en la pantalla para señalar';

  @override
  String get feedbackUndo => 'Deshacer';

  @override
  String get feedbackClear => 'Limpiar';

  @override
  String get feedbackCancel => 'Cancelar';

  @override
  String get feedbackDone => 'Listo';

  @override
  String get feedbackComposerTitle => 'Enviar feedback';

  @override
  String get feedbackNoShot => 'Sin captura — escribe tu nota.';

  @override
  String get feedbackNoteLabel => 'Tu nota';

  @override
  String get feedbackNotePlaceholder =>
      '¿Qué opinas? ¿Qué está mal o se puede mejorar?';

  @override
  String get feedbackThemeLabel => 'Tema (opcional)';

  @override
  String get feedbackThemePlaceholder => 'Sugerido por IA si lo dejas vacío';

  @override
  String get feedbackSubmitError => 'No se pudo enviar. Inténtalo de nuevo.';

  @override
  String get feedbackSubmit => 'Enviar feedback';

  @override
  String get feedbackSavedTitle => '¡Feedback enviado!';

  @override
  String get feedbackSavedHint => 'Gracias — el equipo lo revisará.';

  @override
  String get feedbackClose => 'Cerrar';

  @override
  String get appTitle => 'OX Trabajador';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Contraseña';

  @override
  String get errorFieldRequired => 'Campo obligatorio';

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
  String get errorInvalidEmail => 'E-mail inválido';

  @override
  String get errorPasswordShort => 'Mínimo 6 caracteres';

  @override
  String get errorPasswordMismatch => 'Las contraseñas no coinciden';

  @override
  String commonErrorWithMessage(String message) {
    return 'Error: $message';
  }

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonConfirm => 'Confirmar';

  @override
  String get loginSubtitle => 'Ingresa a tu cuenta de trabajador';

  @override
  String get loginButton => 'Ingresar';

  @override
  String get loginForgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get loginOrContinueWith => 'o continúa con';

  @override
  String get loginNoAccount => '¿No tienes cuenta? ';

  @override
  String get loginRegisterLink => 'Regístrate';

  @override
  String get registerTitle => 'Crear cuenta de trabajador';

  @override
  String get registerNameLabel => 'Nombre completo';

  @override
  String get registerConfirmPasswordLabel => 'Confirmar contraseña';

  @override
  String get registerButton => 'Crear cuenta';

  @override
  String get registerHasAccount => 'Ya tengo cuenta';

  @override
  String get registerWorkerBadge => 'Cuenta de trabajador';

  @override
  String get forgotPasswordTitle => '¿Olvidaste tu contraseña?';

  @override
  String get forgotPasswordSubtitle =>
      'Ingresa tu e-mail y te enviaremos un enlace para restablecer tu contraseña.';

  @override
  String get forgotPasswordSendButton => 'Enviar enlace de restablecimiento';

  @override
  String get forgotPasswordSuccessTitle => '¡E-mail enviado!';

  @override
  String forgotPasswordSuccessBody(String email) {
    return 'Revisa tu bandeja de entrada en $email y haz clic en el enlace para restablecer tu contraseña.';
  }

  @override
  String get forgotPasswordBackToLogin => 'Volver al inicio de sesión';

  @override
  String get resetPasswordTitle => 'Nueva contraseña';

  @override
  String get resetPasswordSubtitle => 'Ingresa y confirma tu nueva contraseña.';

  @override
  String get resetPasswordNewLabel => 'Nueva contraseña';

  @override
  String get resetPasswordConfirmLabel => 'Confirmar nueva contraseña';

  @override
  String get resetPasswordButton => 'Restablecer contraseña';

  @override
  String get resetPasswordSuccess => '¡Contraseña restablecida con éxito!';

  @override
  String get onboardingSkip => 'Omitir';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingStart => 'Comenzar';

  @override
  String get onboardingPage1Title => 'Oportunidades para ti';

  @override
  String get onboardingPage1Subtitle =>
      'Ve proyectos e invitaciones compatibles con tus habilidades y disponibilidad.';

  @override
  String get onboardingPage2Title => 'Ejecuta con claridad';

  @override
  String get onboardingPage2Subtitle =>
      'Sigue las fases, sube evidencias y mantén al cliente informado.';

  @override
  String get onboardingPage3Title => 'Cobra con seguridad';

  @override
  String get onboardingPage3Subtitle =>
      'Pagos vía Stripe Connect tras la aprobación de cada fase por el cliente.';

  @override
  String get navJobs => 'Trabajos';

  @override
  String get navExecution => 'En ejecución';

  @override
  String get navNotifications => 'Notificaciones';

  @override
  String get navPayments => 'Pagos';

  @override
  String get navTools => 'Herramientas';

  @override
  String get navProfile => 'Perfil';

  @override
  String get toolsTitle => 'Herramientas';

  @override
  String get toolsTabAll => 'Todas';

  @override
  String get toolsAvailable => 'Disponible';

  @override
  String get toolsInUse => 'En uso';

  @override
  String toolsInUseBy(String name) {
    return 'En uso por $name';
  }

  @override
  String get toolsYouHave => 'La tienes';

  @override
  String get toolsLoadError => 'Error al cargar herramientas';

  @override
  String get toolsEmpty => 'Sin herramientas en esta categoría';

  @override
  String get toolsEmptySubtitle =>
      'Las herramientas aparecerán aquí cuando estén disponibles para retiro';

  @override
  String get toolsRequest => 'Solicitar';

  @override
  String get toolsReturn => 'Devolver';

  @override
  String get toolsUnavailable => 'No disponible';

  @override
  String get toolsCategory => 'Categoría';

  @override
  String get toolsDetailTitle => 'Herramienta';

  @override
  String get toolsSearchHint => 'Buscar herramientas';

  @override
  String get toolsBadgeAwaitingAdmin => 'Esperando al admin';

  @override
  String toolsPendingHandoff(String name) {
    return 'Devolución pendiente · $name';
  }

  @override
  String get toolsRequestReturn => 'Solicitar devolución';

  @override
  String get toolsAdminConfirmsReturnBody =>
      'Un administrador confirma cuando la herramienta vuelva al almacén.';

  @override
  String get toolsReturnAlreadyPendingTitle => 'Solicitud ya enviada';

  @override
  String get toolsReturnAlreadyPendingBody =>
      'Espera a que un administrador confirme la recepción.';

  @override
  String get toolsReturnRequestRecorded => 'Solicitud de devolución registrada';

  @override
  String get toolsEmptySearch => 'Ninguna herramienta coincide con la búsqueda';

  @override
  String get pushChannelName => 'OX Notificaciones';

  @override
  String get pushChannelDescription => 'Notificaciones de OX Field Services';

  @override
  String get workerStatusAvailable => 'Disponible';

  @override
  String get workerStatusUnavailable => 'No disponible';

  @override
  String workerRating(String rating) {
    return 'Calificación: $rating';
  }

  @override
  String get defaultWorkerName => 'Trabajador';

  @override
  String get jobsActiveSection => 'MIS TRABAJOS ACTIVOS';

  @override
  String get jobsAvailableSection => 'TRABAJOS DISPONIBLES PARA TI';

  @override
  String get jobsNoActive => 'Tus trabajos aparecerán aquí';

  @override
  String get jobsNoActiveSubtitle =>
      'Cuando tengas obras asignadas, aparecerán en esta lista.';

  @override
  String get jobsNoAvailable => 'Tu trabajo aparecerá aquí';

  @override
  String get jobsNoAvailableSubtitle =>
      'Los nuevos trabajos compatibles con tu perfil aparecerán aquí cuando estén disponibles.';

  @override
  String get jobsLoadError => 'Error al cargar trabajos';

  @override
  String get jobCompatibility => 'Compatibilidad: ';

  @override
  String get jobContinueExecution => 'Continuar ejecución';

  @override
  String get jobViewDetails => 'Ver detalles';

  @override
  String phaseOrderLabel(int order) {
    return 'Fase $order';
  }

  @override
  String phaseOrderAndName(int order, String name) {
    return 'Fase $order — $name';
  }

  @override
  String get jobDetailTitle => 'Detalles del trabajo';

  @override
  String get jobInfoSection => 'INFORMACIÓN';

  @override
  String get jobPhasesPaymentsSection => 'FASES Y PAGOS';

  @override
  String get jobInfoDeadline => 'Plazo';

  @override
  String get jobInfoLocation => 'Ubicación';

  @override
  String get jobInfoDescription => 'Descripción';

  @override
  String get jobTotal => 'Total';

  @override
  String get jobTimelineSection => 'ACTIVIDAD';

  @override
  String get jobTimelineLoadMore => 'Cargar más';

  @override
  String get jobTimelineEmpty => 'Sin actividad todavía.';

  @override
  String get jobTimelineFilter => 'Filtrar';

  @override
  String get jobTimelineFilterTitle => 'Tipos de evento';

  @override
  String get jobTimelineFilterHint =>
      'Deja todos sin marcar para ver todos los tipos.';

  @override
  String get jobTimelineApply => 'Aplicar';

  @override
  String jobTimelinePaymentAmount(String amount) {
    return '€ $amount';
  }

  @override
  String get jobTimelineTypeEvidenceUploaded => 'Evidencia subida';

  @override
  String get jobTimelineTypeWorkerComment => 'Comentario';

  @override
  String get jobTimelineTypePhaseStarted => 'Fase iniciada';

  @override
  String get jobTimelineTypePhaseValidated => 'Fase validada';

  @override
  String get jobTimelineTypePhaseRejected => 'Fase rechazada';

  @override
  String get jobTimelineTypePaymentReleased => 'Pago liberado';

  @override
  String get jobAcceptedSuccess => '¡Trabajo aceptado con éxito!';

  @override
  String get jobsNoContractError =>
      'No se encontró un contrato para este proyecto. Espera la asignación del administrador.';

  @override
  String get jobAcceptButton => 'Aceptar trabajo';

  @override
  String get jobDeclineButton => 'Rechazar';

  @override
  String get jobAwaitingPaymentMsg =>
      'Contrato firmado. Esperando que el cliente realice el pago para iniciar la ejecución.';

  @override
  String get jobAwaitingStartMsg =>
      '¡Pago confirmado! El proyecto se activará pronto y las fases aparecerán en la pestaña \"En ejecución\".';

  @override
  String get jobAcceptDialogTitle => 'Aceptar trabajo';

  @override
  String get jobAcceptDialogContent =>
      'Al aceptar, te comprometes a ejecutar todas las fases según lo acordado. ¿Deseas continuar?';

  @override
  String get dialogAccept => 'Aceptar';

  @override
  String get statusInExecution => 'En ejecución';

  @override
  String get statusActiveEscrow => 'Escrow activo';

  @override
  String get statusContractSigned => 'Contrato firmado';

  @override
  String get executionTitle => 'En ejecución';

  @override
  String executionYourPhases(int count) {
    return 'TUS FASES ($count)';
  }

  @override
  String executionFullProjectPhases(int count) {
    return 'Proyecto completo: $count fases';
  }

  @override
  String get executionViewAllPhases => 'Ver todas las fases';

  @override
  String get jobRoleLeadWorker => 'Lead worker';

  @override
  String get jobRoleFieldWorker => 'Field worker';

  @override
  String get jobRoleSupervisor => 'Supervisor';

  @override
  String get jobMyRoleSection => 'TU FUNCIÓN';

  @override
  String jobTeamSizeLabel(int count) {
    return 'Equipo: $count trabajadores en este proyecto';
  }

  @override
  String get jobsEmptyAssignedTitle =>
      'No tienes proyectos asignados en este momento.';

  @override
  String get jobsEmptyAssignedSubtitle =>
      'Contacta al administrador para que te asigne a un proyecto.';

  @override
  String get executionNoPhases => 'Aún no hay trabajo';

  @override
  String get executionNoPhasesSubtitle =>
      'Cuando haya fases en curso, aparecerán aquí.';

  @override
  String executionLoadError(String error) {
    return 'Error al cargar fases: $error';
  }

  @override
  String get phaseExecutionTitle => 'Ejecución de fase';

  @override
  String get phaseChecklist => 'LISTA DE VERIFICACIÓN';

  @override
  String get phaseChecklistItemMaterials => 'Materiales preparados';

  @override
  String get phaseChecklistItemPpe => 'EPP en uso';

  @override
  String get phaseChecklistItemWorkStarted => 'Trabajo iniciado';

  @override
  String get phaseChecklistItemSafety => 'Verificación de seguridad';

  @override
  String get phaseChecklistItemPhotoDoc => 'Documentación fotográfica';

  @override
  String get phaseEvidences => 'EVIDENCIAS';

  @override
  String phaseEvidenceCount(int images, int videos) {
    return '$images foto(s) • $videos video(s)';
  }

  @override
  String phaseAmountLabel(String amount) {
    return '€ $amount en esta fase';
  }

  @override
  String get phaseReadyMsg =>
      '¿Listo para comenzar? Inicia la fase para habilitar la carga de evidencias.';

  @override
  String get phaseStartButton => 'Iniciar fase';

  @override
  String get phaseErrorNotFound => 'Fase no encontrada.';

  @override
  String get phaseErrorNeedEvidenceBeforeSubmit =>
      'Sube al menos una evidencia antes de enviar a revisión.';

  @override
  String get phaseAddMedia => 'Agregar foto / video';

  @override
  String get phaseSubmitButton => 'Marcar fase como completada';

  @override
  String get phaseAddMinPhotos => 'Agrega al menos 3 fotos/videos para enviar';

  @override
  String get phaseAddRequiredMedia =>
      'Debes enviar 1 foto y 1 video (30s a 1m30s).';

  @override
  String get phaseUploadQueueing => 'Preparando envío offline';

  @override
  String get phaseUploadPhoto => 'Enviando foto';

  @override
  String get phaseUploadVideo => 'Enviando video';

  @override
  String get phaseUploadFinishing => 'Finalizando envío';

  @override
  String get phaseOutboxSyncing => 'Sincronizando evidencias...';

  @override
  String get phaseOutboxFailed =>
      'Error al sincronizar evidencias. Inténtalo de nuevo.';

  @override
  String get phaseOutboxPending =>
      'Evidencias guardadas offline y pendientes de envío.';

  @override
  String get phaseOutboxSendNow => 'Enviar ahora';

  @override
  String get phaseReworkRequested => 'Retrabajo solicitado';

  @override
  String get phaseReworkHint =>
      'Agrega nuevas evidencias y vuelve a enviar para revisión.';

  @override
  String get phaseAiChecklistTitle => 'CHECKLIST IA DE LA FASE';

  @override
  String get phaseAiChecklistRequiresPhoto => 'foto recomendada';

  @override
  String get phaseAiWalkthroughButton => 'Walkthrough IA de la fase';

  @override
  String get phaseAiWalkthroughProcessing =>
      'Procesando con IA... esto puede tardar unos segundos';

  @override
  String get phaseAiWalkthroughError =>
      'No fue posible procesar el walkthrough con IA. Continúa la fase normalmente.';

  @override
  String get phaseAiWalkthroughEmpty => 'La IA no devolvió elementos esta vez.';

  @override
  String get phaseAiWalkthroughSheetTitle => 'Checklist generado por IA';

  @override
  String get phaseAiWalkthroughRequiresPhoto =>
      'Se recomienda registrar con foto';

  @override
  String get phaseAiWalkthroughDiscard => 'Descartar';

  @override
  String get phaseAiWalkthroughSaved => 'Checklist IA preparado para la fase.';

  @override
  String get phaseAiWalkthroughSave => 'Guardar checklist';

  @override
  String get phaseAwaitingReview =>
      'Esperando que el cliente revise y valide la fase.';

  @override
  String get phaseSubmittedSuccess => '¡Fase marcada como completada!';

  @override
  String get phaseStartedSuccess =>
      '¡Fase iniciada! Ya puedes subir las evidencias.';

  @override
  String get phaseSubmitDialogTitle => 'Completar fase';

  @override
  String get phaseSubmitDialogContent =>
      'Las evidencias quedan disponibles para que el cliente las vea. El gestor del proyecto solicitará el pago.';

  @override
  String get dialogSend => 'Enviar';

  @override
  String get phaseNoActiveTitle => 'Sin fases en ejecución';

  @override
  String get phaseNoActiveSubtitle =>
      'Acepta un trabajo disponible para comenzar a ejecutar tus fases.';

  @override
  String get phaseStatusInProgress => 'En ejecución';

  @override
  String get phaseStatusUnderReview => 'En revisión';

  @override
  String get phaseStatusEvidenceUploaded => 'Evidencias enviadas';

  @override
  String get phaseStatusValidated => 'Completada';

  @override
  String get phaseStatusRejected => 'Rechazada';

  @override
  String get phaseStatusPending => 'Pendiente';

  @override
  String get phaseStatusAwaitingStart => 'Esperando inicio';

  @override
  String uploadTitle(int count) {
    return 'Evidencias ($count/2)';
  }

  @override
  String get uploadNoPhoto => 'Sin foto seleccionada';

  @override
  String get uploadMinPhotos => 'Mínimo 3 fotos para enviar la fase';

  @override
  String get uploadNoMediaSelected => 'No hay evidencia seleccionada';

  @override
  String get uploadNeedPhotoAndVideo =>
      'Obligatorio: 1 foto y 1 video entre 30s y 1m30s';

  @override
  String get uploadSelectedPhoto => 'Foto seleccionada';

  @override
  String get uploadSelectedVideo => 'Video seleccionado';

  @override
  String uploadSelectedVideoWithDuration(String duration) {
    return 'Video seleccionado ($duration)';
  }

  @override
  String get uploadRecordVideo => 'Grabar video';

  @override
  String get uploadVideoFromGallery => 'Video de la galería';

  @override
  String get uploadConfirmRequired => 'Enviar foto y video';

  @override
  String get uploadVideoDurationInvalid =>
      'El video debe durar entre 30s y 1m30s.';

  @override
  String get uploadTakePhoto => 'Tomar foto';

  @override
  String get uploadFromGallery => 'De la galería';

  @override
  String uploadConfirmButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmar ($count archivos)',
      one: 'Confirmar (1 archivo)',
    );
    return '$_temp0';
  }

  @override
  String get uploadUploading => 'Enviando...';

  @override
  String get uploadSuccess => '¡Evidencias enviadas con éxito!';

  @override
  String uploadError(String error) {
    return 'Error al subir: $error';
  }

  @override
  String get evidenceAiCaptionTitle => 'Leyenda IA';

  @override
  String get evidenceAiCaptionLoading => 'Generando leyenda...';

  @override
  String get evidenceAiCaptionUnavailable => 'Leyenda no disponible';

  @override
  String get evidenceAiCaptionGenerate => 'Generar con IA';

  @override
  String get evidenceAiCaptionGenerateError =>
      'No fue posible generar la leyenda IA.';

  @override
  String get evidenceAiCaptionEditTitle => 'Editar leyenda';

  @override
  String get evidenceAiCaptionEditHint => 'Describe brevemente la evidencia';

  @override
  String get voiceRecorderMicPermissionRequired =>
      'Se requiere permiso de micrófono para grabar.';

  @override
  String get voiceRecorderMicUnavailable => 'Micrófono no disponible.';

  @override
  String get voiceRecorderTitle => 'Comentario de audio';

  @override
  String get voiceRecorderHint =>
      'Graba un mensaje corto. Se enviará junto con el comentario.';

  @override
  String get voiceRecorderStopAndSend => 'Detener y enviar';

  @override
  String get voiceRecorderStartRecording => 'Iniciar grabación';

  @override
  String get notificationsTitle => 'Notificaciones';

  @override
  String get notificationsMarkAllRead => 'Marcar todo como leído';

  @override
  String get notificationsEmpty => 'Sin notificaciones';

  @override
  String get notificationsLoadError => 'Error al cargar';

  @override
  String notificationsLoadErrorWithDetail(String error) {
    return 'Error al cargar: $error';
  }

  @override
  String get paymentsTitle => 'Mis pagos';

  @override
  String get paymentsTotalReceived => 'TOTAL RECIBIDO';

  @override
  String get paymentsReleasedLabel =>
      'Acuerdo directo con el contratista (fuera de OX)';

  @override
  String get paymentsLoadError => 'Error al cargar pagos';

  @override
  String get paymentsEmpty => 'Sin pagos aún';

  @override
  String get paymentsEmptySubtitle =>
      'Los pagos de obra se acuerdan directamente con el contratista.';

  @override
  String get paymentsConnectSetupMessage =>
      'Configura tu cuenta para recibir pagos. Mismo flujo seguro de Stripe que en el perfil.';

  @override
  String get paymentStatusReleased => 'Liberado';

  @override
  String paymentStatusReleasedOn(String date) {
    return 'Liberado el $date';
  }

  @override
  String get paymentStatusPending => 'Esperando liberación';

  @override
  String get paymentDefaultTitle => 'Pago';

  @override
  String get profileTitle => 'Mi perfil';

  @override
  String get profileLogoutTitle => 'Cerrar sesión';

  @override
  String get profileLogoutConfirm => '¿Deseas cerrar sesión?';

  @override
  String get profileStatusSection => 'ESTADO';

  @override
  String get profileSkillsSection => 'HABILIDADES';

  @override
  String get profileAvailabilityLabel => 'Disponibilidad';

  @override
  String get profileShelterLabel => 'Certificación Shelter';

  @override
  String get profileCertifiedValue => 'Certificado';

  @override
  String get profileNotCertifiedValue => 'No certificado';

  @override
  String get profileSkillsHint => 'Toca las habilidades para seleccionarlas';

  @override
  String get profileMarkUnavailable => 'Marcar como no disponible';

  @override
  String get profileMarkAvailable => 'Marcar como disponible';

  @override
  String profileSignoutError(String error) {
    return 'Error al cerrar sesión: $error';
  }

  @override
  String get profilePhotoTitle => 'Foto de perfil';

  @override
  String get profilePhotoChangeHint => 'Toca para cambiar';

  @override
  String get profilePhotoGallery => 'Galería';

  @override
  String get profilePhotoCamera => 'Cámara';

  @override
  String get profilePhotoRemove => 'Eliminar foto';

  @override
  String get profilePhotoPromptTitle => 'Añade una foto de perfil';

  @override
  String get profilePhotoPromptBody =>
      'Ayuda a personalizar tu cuenta. Puedes cambiarla más tarde en el perfil.';

  @override
  String get profilePhotoPromptLater => 'Ahora no';

  @override
  String get profilePhotoUploadError =>
      'No se pudo subir la foto. Inténtalo de nuevo.';

  @override
  String get profilePhotoSizeError =>
      'La imagen es demasiado grande (máx. 5 MB).';

  @override
  String get profilePhotoTypeError => 'Usa JPEG o PNG.';

  @override
  String get profilePhotoRemoveMessage => 'La foto se eliminará de tu cuenta.';

  @override
  String get bankSection => 'CUENTA DE COBRO';

  @override
  String get bankNotStartedDesc =>
      'Toca Configurar para crear tu cuenta Connect e introducir datos bancarios en el formulario seguro de Stripe.';

  @override
  String get bankConfigureButton => 'Configurar ahora';

  @override
  String get bankPendingDesc =>
      'Tu cuenta fue creada, pero aún se necesita información para comenzar a recibir:';

  @override
  String get bankContinueButton => 'Continuar registro';

  @override
  String get bankActivePaymentInfo =>
      'Los pagos se depositan en un máximo de 2 días hábiles después de que el cliente valide cada fase.';

  @override
  String get bankUpdateButton => 'Actualizar datos bancarios';

  @override
  String get bankRestrictedDefault => 'Hay pendientes que bloquean tus cobros.';

  @override
  String get bankResolveButton => 'Resolver pendientes';

  @override
  String get bankStatusActive => 'Activo';

  @override
  String get bankStatusPending => 'En verificación';

  @override
  String get bankStatusRestricted => 'Suspendido';

  @override
  String get bankStatusNotConfigured => 'No configurado';

  @override
  String get bankAccountDefault => 'Cuenta bancaria';

  @override
  String get bankOnboardingError =>
      'No se pudo abrir el enlace de incorporación';

  @override
  String get bankRetryButton => 'Reintentar';

  @override
  String bankStatusError(String error) {
    return 'Error al verificar estado: $error';
  }

  @override
  String get bankReqFullName => 'Nombre completo';

  @override
  String get bankReqBirthDate => 'Fecha de nacimiento';

  @override
  String get bankReqIdDocument => 'Documento de identidad';

  @override
  String get bankReqAddress => 'Dirección residencial';

  @override
  String get bankReqBankData => 'Datos bancarios (IBAN o cuenta)';

  @override
  String get bankReqStripeTerms => 'Aceptar términos de Stripe';

  @override
  String get bankReqProfile => 'Perfil profesional';

  @override
  String get bankStripeDisabledPastDue =>
      'Falta información o hay datos atrasados. Completa el registro en Stripe para volver a cobrar.';

  @override
  String get bankStripeDisabledPendingVerification =>
      'Stripe está verificando tus datos. Vuelve más tarde o completa lo que te pidan.';

  @override
  String get bankStripeDisabledUnderReview =>
      'Tu cuenta está en revisión. Espera o actualiza los datos si Stripe lo solicita.';

  @override
  String get bankStripeDisabledRejected =>
      'Stripe no aceptó esta cuenta de cobros. Contacta con soporte OX si necesitas ayuda.';

  @override
  String get bankReqProductDescription =>
      'Descripción de tu actividad o servicios';

  @override
  String get bankReqBusinessType => 'Tipo de negocio (autónomo o empresa)';

  @override
  String get bankReqRepresentativeDetails => 'Datos del representante legal';

  @override
  String get bankReqRepresentativeAddress => 'Dirección del representante';

  @override
  String get bankReqCompanyInfo => 'Datos de la empresa';

  @override
  String get bankReqContactEmailPhone => 'Correo o teléfono de contacto';

  @override
  String get bankReqWebsiteOrSocial =>
      'Sitio web o presencia online del negocio';

  @override
  String get bankReqAdditionalVerification =>
      'Documento o verificación adicional de Stripe';

  @override
  String get bankReqFallbackStripeForm =>
      'Falta información: complétala en el formulario seguro de Stripe';

  @override
  String get bankConnectBrowserHint =>
      'Abre el flujo de Stripe en el navegador. Al terminar, vuelve a esta app para actualizar el estado.';

  @override
  String get stripeConnectBannerMessage =>
      'Cuenta de pagos incompleta. Completa el perfil para recibir transferencias.';

  @override
  String get stripeConnectBannerCta => 'Ir al perfil';

  @override
  String get notifUserWelcomeTitle => 'Bienvenido a OX Field Service';

  @override
  String get notifUserWelcomeBody => 'Tu cuenta fue creada con éxito.';

  @override
  String get notifWorkerInvitedTitle => 'Invitación a proyecto';

  @override
  String notifWorkerInvitedBody(String projectTitle) {
    return 'Has sido seleccionado para el proyecto \"$projectTitle\".';
  }

  @override
  String get notifWorkerAssignedTitle => 'Asignación confirmada';

  @override
  String notifWorkerAssignedBody(String projectTitle) {
    return 'Estás asignado al proyecto \"$projectTitle\".';
  }

  @override
  String get notifContractCreatedTitle => 'Nuevo contrato';

  @override
  String notifContractCreatedBody(String projectTitle) {
    return 'Has sido asignado al proyecto \"$projectTitle\". Firma el contrato para continuar.';
  }

  @override
  String get notifContractSignedWorkerTitle => 'Contrato firmado';

  @override
  String notifContractSignedWorkerBody(String projectTitle) {
    return 'Firmaste el contrato del proyecto \"$projectTitle\".';
  }

  @override
  String get notifEscrowHeldTitle => 'Pago en escrow';

  @override
  String notifEscrowHeldBody(String projectTitle) {
    return 'El valor del proyecto \"$projectTitle\" está retenido en escrow.';
  }

  @override
  String get notifProjectActivatedTitle => 'Proyecto activo';

  @override
  String notifProjectActivatedBody(String projectTitle) {
    return 'El proyecto \"$projectTitle\" está en marcha.';
  }

  @override
  String get notifPhaseStartedTitle => 'Fase iniciada';

  @override
  String notifPhaseStartedBody(String phaseName, String projectTitle) {
    return 'La fase \"$phaseName\" del proyecto \"$projectTitle\" fue iniciada.';
  }

  @override
  String get notifPhaseValidatedWorkerTitle => 'Fase aprobada';

  @override
  String notifPhaseValidatedWorkerBody(String phaseName, String projectTitle) {
    return 'Tu fase \"$phaseName\" fue aprobada en \"$projectTitle\".';
  }

  @override
  String get notifPhaseRejectedWorkerTitle => 'Fase rechazada';

  @override
  String notifPhaseRejectedWorkerBody(String phaseName, String projectTitle) {
    return 'La fase \"$phaseName\" de \"$projectTitle\" fue rechazada y necesita ajustes.';
  }

  @override
  String get notifPaymentTransferredWorkerTitle => 'Transferencia recibida';

  @override
  String notifPaymentTransferredWorkerBody(String amount, String projectTitle) {
    return 'Se acreditaron € $amount en el proyecto \"$projectTitle\".';
  }

  @override
  String get notifEscrowReleasedWorkerTitle => 'Pago liberado';

  @override
  String notifEscrowReleasedWorkerBody(String projectTitle) {
    return 'El pago del proyecto \"$projectTitle\" fue liberado.';
  }

  @override
  String get notifProjectClosedTitle => 'Proyecto cerrado';

  @override
  String notifProjectClosedBody(String projectTitle) {
    return 'El proyecto \"$projectTitle\" fue cerrado.';
  }

  @override
  String get notifWorkerRatedTitle => 'Nueva calificación';

  @override
  String notifWorkerRatedBody(String score, String projectTitle) {
    return 'Recibiste una calificación de $score en el proyecto \"$projectTitle\".';
  }

  @override
  String get notifProjectCreatedClientTitle => 'Proyecto creado';

  @override
  String notifProjectCreatedClientBody(String projectTitle) {
    return 'El proyecto \"$projectTitle\" fue creado.';
  }

  @override
  String get notifProjectCreatedAdminTitle => 'Nuevo proyecto';

  @override
  String notifProjectCreatedAdminBody(String projectTitle) {
    return 'El cliente creó el proyecto \"$projectTitle\".';
  }

  @override
  String get notifProjectInValidationTitle => 'Proyecto en validación';

  @override
  String notifProjectInValidationBody(String projectTitle) {
    return '\"$projectTitle\" fue enviado a validación.';
  }

  @override
  String get notifProjectMatchedTitle => 'Proyecto en marcha';

  @override
  String notifProjectMatchedBody(String projectTitle) {
    return '$projectTitle está en marcha y aguarda ejecución.';
  }

  @override
  String get notifProjectClosingTitle => 'Proyecto en cierre';

  @override
  String notifProjectClosingBody(String projectTitle) {
    return 'Todas las fases de \"$projectTitle\" fueron validadas. Cierre en curso.';
  }

  @override
  String get notifProjectRejectedTitle => 'Proyecto rechazado';

  @override
  String notifProjectRejectedBody(String projectTitle) {
    return 'El proyecto \"$projectTitle\" fue rechazado.';
  }

  @override
  String get notifProjectUpdatedGenericTitle => 'Proyecto actualizado';

  @override
  String notifProjectUpdatedGenericBody(String projectTitle) {
    return 'El estado del proyecto \"$projectTitle\" cambió.';
  }

  @override
  String get notifPhaseEvidenceUploadedClientTitle => 'Nuevas actualizaciones';

  @override
  String notifPhaseEvidenceUploadedClientBody(
      String workerName, String phaseName, String projectTitle) {
    return '$workerName envió actualizaciones a $phaseName.';
  }

  @override
  String get notifPhaseEvidenceUploadedAdminTitle => 'Nuevas actualizaciones';

  @override
  String notifPhaseEvidenceUploadedAdminBody(
      String workerName, String projectTitle, String phaseName) {
    return '$workerName envió actualizaciones a $phaseName.';
  }

  @override
  String get notifPhaseUnderReviewClientTitle => 'Fase en revisión';

  @override
  String notifPhaseUnderReviewClientBody(
      String phaseName, String projectTitle) {
    return 'La fase \"$phaseName\" de \"$projectTitle\" espera tu validación.';
  }

  @override
  String get notifPhaseValidatedClientTitle => 'Fase validada';

  @override
  String notifPhaseValidatedClientBody(String phaseName, String projectTitle) {
    return 'La fase \"$phaseName\" del proyecto \"$projectTitle\" fue validada.';
  }

  @override
  String get notifPhaseRejectedClientTitle => 'Rechazo registrado';

  @override
  String notifPhaseRejectedClientBody(String phaseName, String projectTitle) {
    return 'La fase \"$phaseName\" fue marcada como rechazada en el proyecto \"$projectTitle\".';
  }

  @override
  String get notifContractSignedClientTitle => 'Contrato firmado';

  @override
  String notifContractSignedClientBody(String projectTitle) {
    return 'El contrato del proyecto \"$projectTitle\" fue firmado por el trabajador.';
  }

  @override
  String get notifContractSignedAdminTitle => 'Contrato firmado';

  @override
  String notifContractSignedAdminBody(String projectTitle) {
    return 'Proyecto \"$projectTitle\" — contrato firmado.';
  }

  @override
  String get notifEscrowReleasedClientTitle => 'Pago completado';

  @override
  String notifEscrowReleasedClientBody(String projectTitle) {
    return 'El pago del proyecto \"$projectTitle\" se transfirió correctamente.';
  }

  @override
  String get notifPaymentTransferredAdminTitle => 'Pago transferido';

  @override
  String notifPaymentTransferredAdminBody(String projectTitle) {
    return 'Proyecto \"$projectTitle\" — transferencia al trabajador registrada.';
  }

  @override
  String get notifPaymentFailedTitle => 'Fallo en el pago';

  @override
  String notifPaymentFailedBody(String projectTitle) {
    return 'No se pudo completar el pago del proyecto \"$projectTitle\".';
  }

  @override
  String get notifPaymentFailedAdminTitle => 'Fallo en el pago';

  @override
  String notifPaymentFailedAdminBody(String projectTitle) {
    return 'Proyecto \"$projectTitle\" — pago fallido.';
  }

  @override
  String get offlineBanner => 'Modo sin conexión';

  @override
  String pendingActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count acciones pendientes',
      one: '1 acción pendiente',
    );
    return '$_temp0';
  }

  @override
  String failedActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fallos',
      one: '1 fallo',
    );
    return '$_temp0';
  }

  @override
  String staleDataAt(String time) {
    return 'Caché sin conexión de $time';
  }

  @override
  String get outboxTrayTitle => 'Sincronización';

  @override
  String get outboxRetry => 'Reintentar ahora';

  @override
  String get outboxDiscard => 'Descartar';

  @override
  String get outboxFailedPermanent => 'Fallo permanente';

  @override
  String get actionEnqueuedOffline => 'Acción encolada para sincronizar';

  @override
  String get navProjects => 'Proyectos';

  @override
  String get commonClear => 'Limpiar';

  @override
  String get commonSeeAll => 'Ver todo';

  @override
  String get loginWelcomeBack => 'Bienvenido de nuevo';

  @override
  String get registerSubtitle => 'Crea tu cuenta de trabajador';

  @override
  String get languageSelectorTitle => 'Idioma';

  @override
  String get homeGreetingMorning => 'Buenos días';

  @override
  String get homeGreetingAfternoon => 'Buenas tardes';

  @override
  String get homeGreetingEvening => 'Buenas noches';

  @override
  String get homeHeaderSubtitle => 'Mira tus proyectos de hoy';

  @override
  String get homeQuickActionMyProjects => 'Mis Proyectos';

  @override
  String get homeQuickActionMap => 'Mapa';

  @override
  String get workerMapTitle => 'Mapa de proyectos';

  @override
  String get workerMapEmpty =>
      'No hay proyectos con direccion para mostrar en el mapa.';

  @override
  String workerMapGeocodeWarning(int count) {
    return '$count proyecto(s) no se pudieron situar en el mapa.';
  }

  @override
  String get workerMapLocationPermissionDenied =>
      'Se necesita permiso de ubicacion para centrar el mapa en tu posicion.';

  @override
  String get homeRecentActivity => 'Actividad reciente';

  @override
  String get homeNoRecentActivity => 'No hay actividad reciente';

  @override
  String get homeNoRecentPhotos =>
      'Aún no hay fotos recientes en tus proyectos.';

  @override
  String homeActivityDaysShort(int days) {
    return '${days}d';
  }

  @override
  String get homeMyWork => 'Mi trabajo';

  @override
  String get homeFilterRecent => 'Recientes';

  @override
  String get homeFilterActive => 'Activos';

  @override
  String get homeFilterFavorites => 'Fases';

  @override
  String get homeDateFilterAll => 'Todos los días';

  @override
  String get homeDateFilterToday => 'Hoy';

  @override
  String get homeDateFilterTomorrow => 'Mañana';

  @override
  String get homeDateFilterPhaseless => 'Sin Fases';

  @override
  String get homeOpenExecution => 'Abrir ejecución';

  @override
  String get homeNoPhaselessProjects => 'Sin proyectos sin fases';

  @override
  String get homeNoPhaselessProjectsSubtitle =>
      'Todos tus proyectos tienen fases configuradas';

  @override
  String get homeNoAssignedProjectTitle => 'Aún no tienes proyectos asignados';

  @override
  String get homeNoAssignedProjectSubtitle =>
      'Cuando te asignen un proyecto, aparecerá aquí.';

  @override
  String get homeNoProjectFound => 'No se encontraron proyectos';

  @override
  String get homeNoProjectFoundSubtitle =>
      'Los proyectos asignados a ti aparecerán aquí';

  @override
  String get homeSeeAll => 'Ver todo';

  @override
  String get homeTeamSectionTitle => 'Mi equipo';

  @override
  String get homeTeamMembersLabel => 'Miembros';

  @override
  String get homeTeamProjectsLabel => 'Proyectos';

  @override
  String get homeTeamEmpty =>
      'Aún no estás en un equipo o no compartes proyecto con tus compañeros.';

  @override
  String get homeTeamYou => 'Tú';

  @override
  String get homeTeamNoSharedProjects =>
      'Aún no hay proyectos vinculados a este equipo.';

  @override
  String get homeProjectPeersTitle => 'Compañeros en tus proyectos';

  @override
  String get homeCrewGroupsTitle => 'Equipos (crew)';

  @override
  String get projectsTitle => 'Proyectos';

  @override
  String get projectsSearchHint => 'Buscar proyectos...';

  @override
  String get projectsFilterAll => 'Todos';

  @override
  String get projectsFilterActive => 'Activos';

  @override
  String get projectsFilterCompleted => 'Completados';

  @override
  String get projectsUnavailableTitle => 'No hay proyectos disponibles ahora';

  @override
  String get projectsUnavailableSubtitle =>
      'Cuando haya proyectos para ti, aparecerán aquí.';

  @override
  String get projectsLoadFailedTitle => 'No se pudieron cargar los proyectos';

  @override
  String get projectsEmptyTitle => 'Sin proyectos';

  @override
  String get projectsEmptySubtitle => 'Tus proyectos asignados aparecen aquí';

  @override
  String projectsNoResults(String query) {
    return 'No hay resultados para \"$query\"';
  }

  @override
  String get projectsStatusSign => 'Firmar';

  @override
  String get projectsStatusActive => 'Activo';

  @override
  String get projectsRoleLead => 'Líder';

  @override
  String get projectsRoleField => 'Campo';

  @override
  String get projectsTeamLabel => 'Equipo';

  @override
  String projectsPhasesProgress(int done, int total) {
    return '$done/$total fases';
  }

  @override
  String get projectStatusAwaiting => 'En espera';

  @override
  String get projectStatusClosing => 'Cerrando';

  @override
  String get projectStatusClosed => 'Cerrado';

  @override
  String get cameraTitle => 'Cámara';

  @override
  String get cameraChooseModeHint => 'Elige un modo abajo para abrir la cámara';

  @override
  String get cameraVideoMode => 'Video';

  @override
  String cameraCaptureError(String error) {
    return 'Error al capturar: $error';
  }

  @override
  String get cameraNoActivePhase =>
      'No se encontró una fase activa. Abre un proyecto primero.';

  @override
  String get cameraNoActivePhaseShort => 'Sin fase activa';

  @override
  String cameraAddedToPhase(String phaseName) {
    return 'Añadido a la fase \"$phaseName\"';
  }

  @override
  String get cameraPreviewTitle => 'Vista previa';

  @override
  String get cameraCapturedVideo => 'Video capturado';

  @override
  String get cameraAiCaptionHint =>
      'La leyenda IA se genera automáticamente después de enviarla a revisión.';

  @override
  String get cameraPhaseLoading => 'Cargando fase…';

  @override
  String get cameraTargetPhaseLabel => 'Enviar a la fase';

  @override
  String get phaseStartingAutomatically => 'Iniciando la fase automáticamente…';

  @override
  String cameraActivePhase(String phaseName) {
    return 'Fase activa: $phaseName';
  }

  @override
  String get cameraDiscard => 'Descartar';

  @override
  String get cameraAddToPhase => 'Añadir a la fase';

  @override
  String get evidenceCommentsTitle => 'Evidencia';

  @override
  String get evidenceCommentsSaveError => 'No se pudo guardar el comentario.';

  @override
  String get evidenceCommentsSendAudioError => 'No se pudo enviar el audio.';

  @override
  String get evidenceCommentsDeleteError =>
      'No se pudo eliminar el comentario.';

  @override
  String get evidenceCommentsNow => 'ahora';

  @override
  String evidenceCommentsMinutesAgo(int minutes) {
    return 'hace $minutes min';
  }

  @override
  String evidenceCommentsHoursAgo(int hours) {
    return 'hace $hours h';
  }

  @override
  String evidenceCommentsLoadError(String error) {
    return 'Error al cargar comentarios: $error';
  }

  @override
  String evidenceCommentsCount(int count) {
    return 'Comentarios ($count)';
  }

  @override
  String get evidenceCommentsEmpty => 'Aún no hay comentarios.';

  @override
  String get evidenceCommentsDeleteAction => 'Eliminar comentario';

  @override
  String get evidenceCommentsListenAudio => 'Escuchar audio';

  @override
  String get evidenceCommentsInputHint => 'Añadir comentario...';

  @override
  String get uploadOpenSettings => 'Configuración';

  @override
  String get uploadEnableLocationHint =>
      'Activa la ubicación en configuración para registrar dónde se tomó la foto.';

  @override
  String get uploadGpsFetching => 'Obteniendo ubicación';

  @override
  String get uploadGpsCaptured => 'Ubicación capturada';

  @override
  String get uploadGpsUnavailable => 'Sin ubicación';

  @override
  String get uploadOfflineSavedHint =>
      'Al confirmar, las evidencias se guardan en el dispositivo y se enviarán cuando haya internet.';

  @override
  String phaseDraftReady(int photos, int videos) {
    return 'Borrador listo: $photos foto(s) y $videos video(s).';
  }

  @override
  String get phaseSelectAtLeastPhotoAndVideo =>
      'Selecciona al menos 1 foto y 1 video.';

  @override
  String get phaseAddPhotoOrVideo => 'Añadir Foto / Video';

  @override
  String phaseLocalQueueSummary(int total, int photos, int videos) {
    return 'Cola local: $total archivo(s) • $photos foto(s) • $videos video(s)';
  }

  @override
  String get phaseSignatureDoneTitle => 'Conclusión firmada';

  @override
  String get phaseSignatureTitle => 'Firma de conclusión';

  @override
  String get phaseSignatureDoneSubtitle => 'Firma registrada con éxito.';

  @override
  String get phaseSignaturePendingSubtitle =>
      'Completa todo el checklist para habilitar la firma.';

  @override
  String get phaseSignConclusionAction => 'Firmar conclusión';

  @override
  String get phaseSignSheetTitle => 'Firmar conclusión de la fase';

  @override
  String get phaseSignAboveHint => 'Firma arriba';

  @override
  String get phaseResponsibleRole => 'Función: Responsable técnico';

  @override
  String get phaseEmptySignatureError => 'Firma vacía. Firma para continuar.';

  @override
  String get phaseSignatureSavedSuccess => 'Firma registrada con éxito';

  @override
  String get phaseConfirmSignatureAction => 'Confirmar firma';

  @override
  String get phaseAddContentTitle => 'Añadir contenido';

  @override
  String get phaseAddContentSubtitle =>
      'Elige capturar con cámara o seleccionar varios archivos de la galería.';

  @override
  String get phaseCaptureMediaAction => 'Capturar (foto o video)';

  @override
  String get phaseGalleryMultiSelectAction => 'Galería (multiselección)';

  @override
  String phaseQueueUpdated(int total, int photos, int videos) {
    return 'Cola actualizada: +$total archivo(s) ($photos foto(s), $videos video(s)).';
  }

  @override
  String get cameraSendToProject => 'Enviar al proyecto';

  @override
  String cameraSendBatchToProject(int count) {
    return 'Enviar $count al proyecto';
  }

  @override
  String cameraAddBatchToPhase(int count) {
    return 'Añadir $count a la fase';
  }

  @override
  String get cameraAddMore => 'Añadir más';

  @override
  String get cameraDiscardItem => 'Quitar este elemento';

  @override
  String cameraUploadingProgress(int current, int total) {
    return 'Enviando $current de $total…';
  }

  @override
  String cameraBatchPartial(int success, int failed) {
    return '$success enviados, $failed fallaron';
  }

  @override
  String cameraBatchEnqueued(int count) {
    return '$count elementos en cola — subiendo en segundo plano';
  }

  @override
  String projectUploadInProgress(int current, int total) {
    return 'Enviando $current de $total…';
  }

  @override
  String projectUploadFailed(int count) {
    return '$count fallaron — toca para reintentar';
  }

  @override
  String get projectUploadBackground => 'Subiendo archivos en segundo plano…';

  @override
  String get projectOverviewTabProject => 'Proyecto';

  @override
  String get projectOverviewSelectPhaseForMedia =>
      'Toca una fase abajo: la cámara envía a la fase seleccionada.';

  @override
  String get projectOverviewPhaseCompletedNoMedia =>
      'Esta fase ya está completada. Elige otra fase.';

  @override
  String get projectOverviewPhaseNoMediaStatus =>
      'No se puede adjuntar multimedia en este estado de la fase.';

  @override
  String get projectOverviewPhaseInvalid =>
      'Esta fase no pertenece a este proyecto.';

  @override
  String projectOverviewMediaSection(int count) {
    return 'Multimedia ($count)';
  }

  @override
  String get projectOverviewMediaEmpty => 'Aún no hay multimedia';

  @override
  String get jobTabPhases => 'Fases';

  @override
  String get jobTabActivity => 'Actividad';

  @override
  String get jobTabDocs => 'Docs';

  @override
  String get jobNoPhasesRegistered => 'No hay fases registradas';

  @override
  String get jobProjectPhasesSection => 'FASES DEL PROYECTO';

  @override
  String get jobDocumentsSection => 'DOCUMENTOS';

  @override
  String get jobAddDocument => 'Añadir documento';

  @override
  String get jobNoDocuments => 'No hay documentos enviados';

  @override
  String get jobDocumentUploadedSuccess => 'Documento enviado con éxito';

  @override
  String get jobDocumentTypeContract => 'Contrato';

  @override
  String get jobDocumentTypeInspection => 'Informe';

  @override
  String get jobDocumentTypeWorkOrder => 'Orden de servicio';

  @override
  String get jobDocumentTypeOther => 'Otro';

  @override
  String get jobDocumentPreviewTitle => 'Vista previa';

  @override
  String get nativeCameraNoCameraFound => 'No se encontró ninguna cámara.';

  @override
  String get nativeCameraOpenFailed => 'No se pudo abrir la cámara.';

  @override
  String get nativeCameraInitFailed => 'Error al inicializar la cámara.';

  @override
  String get nativeCameraCapturePhotoError => 'Error al capturar la foto.';

  @override
  String get nativeCameraDone => 'Listo';

  @override
  String get nativeCameraBack => 'Volver';

  @override
  String get timerSectionLabel => 'TIEMPO EN OBRA';

  @override
  String get timerStart => 'Iniciar ejecución';

  @override
  String get timerPause => 'Pausar';

  @override
  String get timerResume => 'Reanudar';

  @override
  String get timerComplete => 'Finalizar fase';

  @override
  String get timerInsideSite => 'En obra';

  @override
  String get timerOutsideSite => 'Fuera de obra — pausado';

  @override
  String get timerLocationUnknown => 'Ubicación desconocida';

  @override
  String get timerStatusIdle => 'Listo para empezar';

  @override
  String get timerStatusRunning => 'En curso';

  @override
  String get timerStatusPausedManual => 'Pausado manualmente';

  @override
  String get timerStatusPausedGeofence => 'Pausado — saliste de la obra';

  @override
  String get timerStatusClosing => 'Guardando...';

  @override
  String get timerStatusStarting => 'Iniciando...';

  @override
  String get timerPermissionRequired =>
      'Conceder ubicación SIEMPRE para cronometrar';

  @override
  String get timerPermissionGrant => 'Conceder permiso';

  @override
  String timerOfflineQueued(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString eventos pendientes de sincronizar',
      one: '1 evento pendiente de sincronizar',
    );
    return '$_temp0';
  }

  @override
  String get timerSyncedAllUp => 'Todo sincronizado';

  @override
  String get timerNoGeofenceConfigured =>
      'Esta obra no tiene geofence configurado. Contacta al admin.';

  @override
  String get timerAskAdmin => 'Pedir al admin';

  @override
  String get timerSegmentsLabel => 'Segmentos';

  @override
  String timerOpenedAt(String time) {
    return 'Iniciado a las $time';
  }

  @override
  String get timerStopConfirmTitle => '¿Finalizar fase?';

  @override
  String get timerStopConfirmBody =>
      'El cronómetro se cerrará y la fase pasará a revisión. Esta acción no se puede deshacer.';

  @override
  String get timerStopConfirmAction => 'Finalizar fase';

  @override
  String get timerErrorTitle => 'No se pudo iniciar';

  @override
  String get timerErrorAnotherActive =>
      'Otra fase está activa. Ciérrala antes de iniciar esta.';

  @override
  String get timerGoToActivePhase => 'Ir a la fase';

  @override
  String get timerErrorLocationUnavailable =>
      'GPS no disponible. Verifica que la ubicación esté activa.';

  @override
  String get timerErrorNotAuthenticated =>
      'Sesión expirada. Inicia sesión nuevamente.';

  @override
  String get timerErrorOutsideGeofence =>
      'Estás fuera del radio de la obra. Acércate para iniciar.';

  @override
  String timerErrorOutsideGeofenceDist(String dist, String max) {
    return 'Estás a $dist m de la obra (máx $max m). Acércate para iniciar.';
  }

  @override
  String get timerErrorNotAssigned =>
      'Ya no estás asignado a esta fase. Habla con el responsable.';

  @override
  String get timerErrorPhaseInvalidStatus =>
      'Esta fase no puede iniciarse en este momento. Actualiza la página.';

  @override
  String get errorWrongCredentials =>
      'Correo o contraseña incorrectos. Verifica e intenta de nuevo.';

  @override
  String get errorEmailNotConfirmed =>
      'Confirma tu correo antes de entrar. Revisa tu bandeja de entrada.';
}
