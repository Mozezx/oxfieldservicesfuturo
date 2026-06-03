// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get agentTitle => 'Assistente OX';

  @override
  String get agentSubtitle => 'Assistente de campo';

  @override
  String get agentNewChat => 'Nova conversa';

  @override
  String get agentHistory => 'Histórico';

  @override
  String get agentClose => 'Fechar';

  @override
  String get agentEmptyTitle => 'Olá! Em que posso ajudar?';

  @override
  String get agentEmptyHint =>
      'Pergunta sobre os teus trabalhos, horários ou pagamentos.';

  @override
  String get agentSuggestion1 => 'Que trabalhos tenho atribuídos?';

  @override
  String get agentSuggestion2 => 'Qual é o meu horário de hoje?';

  @override
  String get agentSuggestion3 => 'Quanto recebi este mês?';

  @override
  String agentUsingTool(String tool) {
    return 'A consultar $tool…';
  }

  @override
  String get agentThinking => 'A pensar…';

  @override
  String get agentLoadingThreads => 'A carregar conversas…';

  @override
  String get agentNoThreads => 'Ainda não tens conversas.';

  @override
  String get agentConfirmLabel => 'Confirmar ação';

  @override
  String get agentConfirmGeneric => 'Confirmas esta ação?';

  @override
  String get agentConfirm => 'Confirmar';

  @override
  String get agentCancel => 'Cancelar';

  @override
  String get agentPlaceholder => 'Escreve uma mensagem…';

  @override
  String get agentPlaceholderPending => 'Confirma a ação acima…';

  @override
  String get agentMicRecording => 'A gravar… toca para parar';

  @override
  String get agentFeedbackTooltip => 'Enviar feedback (desenhar no ecrã)';

  @override
  String get agentAttach => 'Anexar imagem';

  @override
  String get agentMicStart => 'Gravar voz';

  @override
  String get agentMicStop => 'Parar gravação';

  @override
  String get agentAttachError => 'Falha ao enviar a imagem.';

  @override
  String get agentMicError => 'Falha na transcrição.';

  @override
  String get agentMicDenied => 'Permite o microfone para usar a voz.';

  @override
  String get feedbackDrawHint => 'Desenha sobre o ecrã para apontar';

  @override
  String get feedbackUndo => 'Anular';

  @override
  String get feedbackClear => 'Limpar';

  @override
  String get feedbackCancel => 'Cancelar';

  @override
  String get feedbackDone => 'Concluir';

  @override
  String get feedbackComposerTitle => 'Enviar feedback';

  @override
  String get feedbackNoShot => 'Sem captura de ecrã — escreve a tua nota.';

  @override
  String get feedbackNoteLabel => 'A tua nota';

  @override
  String get feedbackNotePlaceholder =>
      'O que achas? O que está mal ou pode melhorar?';

  @override
  String get feedbackThemeLabel => 'Tema (opcional)';

  @override
  String get feedbackThemePlaceholder => 'Sugerido por IA se deixares vazio';

  @override
  String get feedbackSubmitError => 'Não foi possível enviar. Tenta de novo.';

  @override
  String get feedbackSubmit => 'Enviar feedback';

  @override
  String get feedbackSavedTitle => 'Feedback enviado!';

  @override
  String get feedbackSavedHint => 'Obrigado — a equipa vai analisar.';

  @override
  String get feedbackClose => 'Fechar';

  @override
  String get appTitle => 'OX Trabalhador';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Senha';

  @override
  String get errorFieldRequired => 'Campo obrigatório';

  @override
  String get errorOffline =>
      'Sem internet. Verifique sua conexão e tente novamente.';

  @override
  String get errorTimeout =>
      'A conexão demorou mais que o esperado. Tente novamente.';

  @override
  String get errorServerUnavailable =>
      'Serviço temporariamente indisponível. Tente novamente.';

  @override
  String get errorApiFailed =>
      'Não foi possível concluir a ação agora. Tente novamente.';

  @override
  String get errorUnauthorized =>
      'Sua sessão expirou. Entre novamente para continuar.';

  @override
  String get errorForbidden =>
      'Você não tem permissão para realizar esta ação.';

  @override
  String get errorNotFound => 'Não encontramos o recurso solicitado.';

  @override
  String get errorTryAgain => 'Tentar novamente';

  @override
  String get errorInvalidEmail => 'E-mail inválido';

  @override
  String get errorPasswordShort => 'Mínimo 6 caracteres';

  @override
  String get errorPasswordMismatch => 'Senhas não coincidem';

  @override
  String commonErrorWithMessage(String message) {
    return 'Erro: $message';
  }

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonConfirm => 'Confirmar';

  @override
  String get loginSubtitle => 'Entre na sua conta de trabalhador';

  @override
  String get loginButton => 'Entrar';

  @override
  String get loginForgotPassword => 'Esqueceu a senha?';

  @override
  String get loginOrContinueWith => 'ou continue com';

  @override
  String get loginNoAccount => 'Não tem conta? ';

  @override
  String get loginRegisterLink => 'Cadastre-se';

  @override
  String get registerTitle => 'Criar conta de trabalhador';

  @override
  String get registerNameLabel => 'Nome completo';

  @override
  String get registerConfirmPasswordLabel => 'Confirmar senha';

  @override
  String get registerButton => 'Criar conta';

  @override
  String get registerHasAccount => 'Já tenho conta';

  @override
  String get registerWorkerBadge => 'Conta de trabalhador';

  @override
  String get forgotPasswordTitle => 'Esqueceu a senha?';

  @override
  String get forgotPasswordSubtitle =>
      'Digite seu e-mail e enviaremos um link para redefinir sua senha.';

  @override
  String get forgotPasswordSendButton => 'Enviar link de redefinição';

  @override
  String get forgotPasswordSuccessTitle => 'E-mail enviado!';

  @override
  String forgotPasswordSuccessBody(String email) {
    return 'Verifique sua caixa de entrada em $email e clique no link para redefinir sua senha.';
  }

  @override
  String get forgotPasswordBackToLogin => 'Voltar ao login';

  @override
  String get resetPasswordTitle => 'Nova senha';

  @override
  String get resetPasswordSubtitle => 'Digite e confirme sua nova senha.';

  @override
  String get resetPasswordNewLabel => 'Nova senha';

  @override
  String get resetPasswordConfirmLabel => 'Confirmar nova senha';

  @override
  String get resetPasswordButton => 'Redefinir senha';

  @override
  String get resetPasswordSuccess => 'Senha redefinida com sucesso!';

  @override
  String get onboardingSkip => 'Pular';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingStart => 'Começar';

  @override
  String get onboardingPage1Title => 'Oportunidades para você';

  @override
  String get onboardingPage1Subtitle =>
      'Veja projetos e convites compatíveis com suas habilidades e disponibilidade.';

  @override
  String get onboardingPage2Title => 'Execute com clareza';

  @override
  String get onboardingPage2Subtitle =>
      'Acompanhe fases, envie evidências e mantenha o cliente informado.';

  @override
  String get onboardingPage3Title => 'Receba com segurança';

  @override
  String get onboardingPage3Subtitle =>
      'Pagamentos via Stripe Connect após a aprovação de cada fase pelo cliente.';

  @override
  String get navJobs => 'Jobs';

  @override
  String get navExecution => 'Em Execução';

  @override
  String get navNotifications => 'Notificações';

  @override
  String get navPayments => 'Pagamentos';

  @override
  String get navTools => 'Ferram.';

  @override
  String get navProfile => 'Perfil';

  @override
  String get toolsTitle => 'Ferramentas';

  @override
  String get toolsTabAll => 'Todos';

  @override
  String get toolsAvailable => 'Disponível';

  @override
  String get toolsInUse => 'Em uso';

  @override
  String toolsInUseBy(String name) {
    return 'Em uso por $name';
  }

  @override
  String get toolsYouHave => 'Consigo';

  @override
  String get toolsLoadError => 'Erro ao carregar ferramentas';

  @override
  String get toolsEmpty => 'Nenhuma ferramenta nesta categoria';

  @override
  String get toolsEmptySubtitle =>
      'As ferramentas aparecem aqui quando disponíveis para retirada';

  @override
  String get toolsRequest => 'Solicitar';

  @override
  String get toolsReturn => 'Devolver';

  @override
  String get toolsUnavailable => 'Indisponível';

  @override
  String get toolsCategory => 'Categoria';

  @override
  String get toolsDetailTitle => 'Ferramenta';

  @override
  String get toolsSearchHint => 'Pesquisar ferramentas';

  @override
  String get toolsBadgeAwaitingAdmin => 'À espera do admin';

  @override
  String toolsPendingHandoff(String name) {
    return 'Devolução pendente · $name';
  }

  @override
  String get toolsRequestReturn => 'Pedir devolução';

  @override
  String get toolsAdminConfirmsReturnBody =>
      'Um administrador confirma quando a ferramenta estiver de volta no armazém.';

  @override
  String get toolsReturnAlreadyPendingTitle => 'Pedido já enviado';

  @override
  String get toolsReturnAlreadyPendingBody =>
      'Aguarde a confirmação de um administrador.';

  @override
  String get toolsReturnRequestRecorded => 'Pedido de devolução registado';

  @override
  String get toolsEmptySearch => 'Nenhuma ferramenta corresponde à pesquisa';

  @override
  String get pushChannelName => 'OX Notificações';

  @override
  String get pushChannelDescription => 'Notificações do OX Field Services';

  @override
  String get workerStatusAvailable => 'Disponível';

  @override
  String get workerStatusUnavailable => 'Indisponível';

  @override
  String workerRating(String rating) {
    return 'Avaliação: $rating';
  }

  @override
  String get defaultWorkerName => 'Trabalhador';

  @override
  String get jobsActiveSection => 'MEUS JOBS ATIVOS';

  @override
  String get jobsAvailableSection => 'JOBS DISPONÍVEIS PARA VOCÊ';

  @override
  String get jobsNoActive => 'Seus trabalhos aparecerão aqui';

  @override
  String get jobsNoActiveSubtitle =>
      'Quando tiver obras atribuídas, elas aparecerão nesta lista.';

  @override
  String get jobsNoAvailable => 'Seu trabalho vai aparecer aqui';

  @override
  String get jobsNoAvailableSubtitle =>
      'Novos trabalhos compatíveis com o seu perfil aparecerão aqui quando estiverem disponíveis.';

  @override
  String get jobsLoadError => 'Erro ao carregar jobs';

  @override
  String get jobCompatibility => 'Compatibilidade: ';

  @override
  String get jobContinueExecution => 'Continuar execução';

  @override
  String get jobViewDetails => 'Ver detalhes';

  @override
  String phaseOrderLabel(int order) {
    return 'Fase $order';
  }

  @override
  String phaseOrderAndName(int order, String name) {
    return 'Fase $order — $name';
  }

  @override
  String get jobDetailTitle => 'Detalhes do Job';

  @override
  String get jobInfoSection => 'INFORMAÇÕES';

  @override
  String get jobPhasesPaymentsSection => 'FASES E PAGAMENTOS';

  @override
  String get jobInfoDeadline => 'Prazo';

  @override
  String get jobInfoLocation => 'Local';

  @override
  String get jobInfoDescription => 'Descrição';

  @override
  String get jobTotal => 'Total';

  @override
  String get jobTimelineSection => 'ATIVIDADE';

  @override
  String get jobTimelineLoadMore => 'Carregar mais';

  @override
  String get jobTimelineEmpty => 'Ainda sem atividade.';

  @override
  String get jobTimelineFilter => 'Filtrar';

  @override
  String get jobTimelineFilterTitle => 'Tipos de evento';

  @override
  String get jobTimelineFilterHint =>
      'Deixe todos desmarcados para ver todos os tipos.';

  @override
  String get jobTimelineApply => 'Aplicar';

  @override
  String jobTimelinePaymentAmount(String amount) {
    return '€ $amount';
  }

  @override
  String get jobTimelineTypeEvidenceUploaded => 'Evidência enviada';

  @override
  String get jobTimelineTypeWorkerComment => 'Comentário';

  @override
  String get jobTimelineTypePhaseStarted => 'Fase iniciada';

  @override
  String get jobTimelineTypePhaseValidated => 'Fase validada';

  @override
  String get jobTimelineTypePhaseRejected => 'Fase rejeitada';

  @override
  String get jobTimelineTypePaymentReleased => 'Pagamento libertado';

  @override
  String get jobAcceptedSuccess => 'Job aceito com sucesso!';

  @override
  String get jobsNoContractError =>
      'Nenhum contrato encontrado para este projeto. Aguarde a atribuição do admin.';

  @override
  String get jobAcceptButton => 'Aceitar Job';

  @override
  String get jobDeclineButton => 'Recusar';

  @override
  String get jobAwaitingPaymentMsg =>
      'Contrato assinado. Aguardando o cliente efetuar o pagamento para iniciar a execução.';

  @override
  String get jobAwaitingStartMsg =>
      'Pagamento confirmado! O projeto será ativado em breve e as fases aparecerão na aba \"Em Execução\".';

  @override
  String get jobAcceptDialogTitle => 'Aceitar Job';

  @override
  String get jobAcceptDialogContent =>
      'Ao aceitar, você se compromete a executar todas as fases conforme acordado. Deseja continuar?';

  @override
  String get dialogAccept => 'Aceitar';

  @override
  String get statusInExecution => 'Em execução';

  @override
  String get statusActiveEscrow => 'Escrow ativo';

  @override
  String get statusContractSigned => 'Contrato assinado';

  @override
  String get executionTitle => 'Em Execução';

  @override
  String executionYourPhases(int count) {
    return 'SUAS FASES ($count)';
  }

  @override
  String executionFullProjectPhases(int count) {
    return 'Projeto completo: $count fases';
  }

  @override
  String get executionViewAllPhases => 'Ver todas as fases';

  @override
  String get jobRoleLeadWorker => 'Lead worker';

  @override
  String get jobRoleFieldWorker => 'Field worker';

  @override
  String get jobRoleSupervisor => 'Supervisor';

  @override
  String get jobMyRoleSection => 'SUA FUNÇÃO';

  @override
  String jobTeamSizeLabel(int count) {
    return 'Equipe: $count workers neste projeto';
  }

  @override
  String get jobsEmptyAssignedTitle =>
      'Nenhum projeto atribuído a você no momento.';

  @override
  String get jobsEmptyAssignedSubtitle =>
      'Entre em contato com o admin para ser atribuído a um projeto.';

  @override
  String get executionNoPhases => 'Nenhum trabalho ainda';

  @override
  String get executionNoPhasesSubtitle =>
      'Quando houver fases em execução, elas aparecerão aqui.';

  @override
  String executionLoadError(String error) {
    return 'Erro ao carregar fases: $error';
  }

  @override
  String get phaseExecutionTitle => 'Execução da Fase';

  @override
  String get phaseChecklist => 'CHECKLIST DA FASE';

  @override
  String get phaseChecklistItemMaterials => 'Materiais separados';

  @override
  String get phaseChecklistItemPpe => 'EPIs utilizados';

  @override
  String get phaseChecklistItemWorkStarted => 'Trabalho iniciado';

  @override
  String get phaseChecklistItemSafety => 'Verificação de segurança';

  @override
  String get phaseChecklistItemPhotoDoc => 'Documentação fotográfica';

  @override
  String get phaseEvidences => 'EVIDÊNCIAS';

  @override
  String phaseEvidenceCount(int images, int videos) {
    return '$images foto(s) • $videos vídeo(s)';
  }

  @override
  String phaseAmountLabel(String amount) {
    return '€ $amount nesta fase';
  }

  @override
  String get phaseReadyMsg =>
      'Pronto para começar? Inicie a fase para liberar o upload de evidências.';

  @override
  String get phaseStartButton => 'Iniciar Fase';

  @override
  String get phaseErrorNotFound => 'Fase não encontrada.';

  @override
  String get phaseErrorNeedEvidenceBeforeSubmit =>
      'Faça upload de pelo menos uma evidência antes de enviar para revisão.';

  @override
  String get phaseAddMedia => 'Adicionar foto / vídeo';

  @override
  String get phaseSubmitButton => 'Marcar fase como concluída';

  @override
  String get phaseAddMinPhotos =>
      'Adicione pelo menos 3 fotos/vídeos para poder enviar';

  @override
  String get phaseAddRequiredMedia =>
      'É obrigatório enviar 1 foto e 1 vídeo (30s a 1m30s).';

  @override
  String get phaseUploadQueueing => 'Preparando envio offline';

  @override
  String get phaseUploadPhoto => 'Enviando foto';

  @override
  String get phaseUploadVideo => 'Enviando vídeo';

  @override
  String get phaseUploadFinishing => 'Finalizando envio';

  @override
  String get phaseOutboxSyncing => 'Sincronizando evidências...';

  @override
  String get phaseOutboxFailed =>
      'Falha ao sincronizar evidências. Tente novamente.';

  @override
  String get phaseOutboxPending =>
      'Evidências salvas offline e pendentes de envio.';

  @override
  String get phaseOutboxSendNow => 'Enviar agora';

  @override
  String get phaseReworkRequested => 'Retrabalho solicitado';

  @override
  String get phaseReworkHint =>
      'Adicione novas evidências e reenvie para revisão.';

  @override
  String get phaseAiChecklistTitle => 'CHECKLIST IA DA FASE';

  @override
  String get phaseAiChecklistRequiresPhoto => 'recomenda foto';

  @override
  String get phaseAiWalkthroughButton => 'Walkthrough IA da fase';

  @override
  String get phaseAiWalkthroughProcessing =>
      'Processando com IA... isso pode levar alguns segundos';

  @override
  String get phaseAiWalkthroughError =>
      'Não foi possível processar o walkthrough com IA. Continue a fase normalmente.';

  @override
  String get phaseAiWalkthroughEmpty => 'A IA não retornou itens desta vez.';

  @override
  String get phaseAiWalkthroughSheetTitle => 'Checklist Gerado pela IA';

  @override
  String get phaseAiWalkthroughRequiresPhoto => 'Recomenda registrar com foto';

  @override
  String get phaseAiWalkthroughDiscard => 'Descartar';

  @override
  String get phaseAiWalkthroughSaved => 'Checklist IA preparado para a fase.';

  @override
  String get phaseAiWalkthroughSave => 'Salvar checklist';

  @override
  String get phaseAwaitingReview =>
      'Aguardando o cliente revisar e validar a fase.';

  @override
  String get phaseSubmittedSuccess => 'Fase marcada como concluída!';

  @override
  String get phaseStartedSuccess =>
      'Fase iniciada! Você pode subir as evidências.';

  @override
  String get phaseSubmitDialogTitle => 'Concluir fase';

  @override
  String get phaseSubmitDialogContent =>
      'As evidências ficam disponíveis para o cliente visualizar. O pagamento será solicitado pelo gestor do projeto.';

  @override
  String get dialogSend => 'Enviar';

  @override
  String get phaseNoActiveTitle => 'Nenhuma fase em execução';

  @override
  String get phaseNoActiveSubtitle =>
      'Aceite um job disponível para começar a executar suas fases.';

  @override
  String get phaseStatusInProgress => 'Em execução';

  @override
  String get phaseStatusUnderReview => 'Em revisão';

  @override
  String get phaseStatusEvidenceUploaded => 'Evidências enviadas';

  @override
  String get phaseStatusValidated => 'Concluída';

  @override
  String get phaseStatusRejected => 'Rejeitada';

  @override
  String get phaseStatusPending => 'Pendente';

  @override
  String get phaseStatusAwaitingStart => 'Aguardando início';

  @override
  String uploadTitle(int count) {
    return 'Evidências ($count/2)';
  }

  @override
  String get uploadNoPhoto => 'Nenhuma foto selecionada';

  @override
  String get uploadMinPhotos => 'Mínimo 3 fotos para enviar a fase';

  @override
  String get uploadNoMediaSelected => 'Nenhuma evidência selecionada';

  @override
  String get uploadNeedPhotoAndVideo =>
      'Obrigatório: 1 foto e 1 vídeo entre 30s e 1m30s';

  @override
  String get uploadSelectedPhoto => 'Foto selecionada';

  @override
  String get uploadSelectedVideo => 'Vídeo selecionado';

  @override
  String uploadSelectedVideoWithDuration(String duration) {
    return 'Vídeo selecionado ($duration)';
  }

  @override
  String get uploadRecordVideo => 'Gravar vídeo';

  @override
  String get uploadVideoFromGallery => 'Vídeo da galeria';

  @override
  String get uploadConfirmRequired => 'Enviar foto e vídeo';

  @override
  String get uploadVideoDurationInvalid =>
      'O vídeo deve ter entre 30s e 1m30s.';

  @override
  String get uploadTakePhoto => 'Tirar foto';

  @override
  String get uploadFromGallery => 'Da galeria';

  @override
  String uploadConfirmButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmar ($count arquivos)',
      one: 'Confirmar (1 arquivo)',
    );
    return '$_temp0';
  }

  @override
  String get uploadUploading => 'Enviando...';

  @override
  String get uploadSuccess => 'Evidências enviadas com sucesso!';

  @override
  String uploadError(String error) {
    return 'Erro no upload: $error';
  }

  @override
  String get evidenceAiCaptionTitle => 'Legenda IA';

  @override
  String get evidenceAiCaptionLoading => 'Gerando legenda...';

  @override
  String get evidenceAiCaptionUnavailable => 'Legenda indisponível';

  @override
  String get evidenceAiCaptionGenerate => 'Gerar com IA';

  @override
  String get evidenceAiCaptionGenerateError =>
      'Não foi possível gerar a legenda IA.';

  @override
  String get evidenceAiCaptionEditTitle => 'Editar legenda';

  @override
  String get evidenceAiCaptionEditHint => 'Descreva rapidamente a evidência';

  @override
  String get voiceRecorderMicPermissionRequired =>
      'Permissão do microfone necessária para gravar.';

  @override
  String get voiceRecorderMicUnavailable => 'Microfone não disponível.';

  @override
  String get voiceRecorderTitle => 'Comentário em áudio';

  @override
  String get voiceRecorderHint =>
      'Grave uma mensagem curta. Ela será enviada junto ao comentário.';

  @override
  String get voiceRecorderStopAndSend => 'Parar e enviar';

  @override
  String get voiceRecorderStartRecording => 'Iniciar gravação';

  @override
  String get notificationsTitle => 'Notificações';

  @override
  String get notificationsMarkAllRead => 'Ler todas';

  @override
  String get notificationsEmpty => 'Nenhuma notificação';

  @override
  String get notificationsLoadError => 'Erro ao carregar';

  @override
  String notificationsLoadErrorWithDetail(String error) {
    return 'Erro ao carregar: $error';
  }

  @override
  String get paymentsTitle => 'Meus Pagamentos';

  @override
  String get paymentsTotalReceived => 'TOTAL RECEBIDO';

  @override
  String get paymentsReleasedLabel =>
      'Acordo direto com o contratante (fora da OX)';

  @override
  String get paymentsLoadError => 'Erro ao carregar pagamentos';

  @override
  String get paymentsEmpty => 'Nenhum pagamento ainda';

  @override
  String get paymentsEmptySubtitle =>
      'O pagamento das obras é combinado diretamente com o contratante.';

  @override
  String get paymentsConnectSetupMessage =>
      'Configure sua conta para receber pagamentos. O botão abre o mesmo fluxo seguro da Stripe usado no perfil.';

  @override
  String get paymentStatusReleased => 'Liberado';

  @override
  String paymentStatusReleasedOn(String date) {
    return 'Liberado em $date';
  }

  @override
  String get paymentStatusPending => 'Aguardando liberação';

  @override
  String get paymentDefaultTitle => 'Pagamento';

  @override
  String get profileTitle => 'Meu Perfil';

  @override
  String get profileLogoutTitle => 'Sair';

  @override
  String get profileLogoutConfirm => 'Deseja sair da sua conta?';

  @override
  String get profileStatusSection => 'STATUS';

  @override
  String get profileSkillsSection => 'HABILIDADES';

  @override
  String get profileAvailabilityLabel => 'Disponibilidade';

  @override
  String get profileShelterLabel => 'Certificação Shelter';

  @override
  String get profileCertifiedValue => 'Certificado';

  @override
  String get profileNotCertifiedValue => 'Não certificado';

  @override
  String get profileSkillsHint => 'Toque nas habilidades para selecioná-las';

  @override
  String get profileMarkUnavailable => 'Marcar como Indisponível';

  @override
  String get profileMarkAvailable => 'Marcar como Disponível';

  @override
  String profileSignoutError(String error) {
    return 'Erro ao sair: $error';
  }

  @override
  String get profilePhotoTitle => 'Foto de perfil';

  @override
  String get profilePhotoChangeHint => 'Toque para alterar';

  @override
  String get profilePhotoGallery => 'Galeria';

  @override
  String get profilePhotoCamera => 'Câmera';

  @override
  String get profilePhotoRemove => 'Remover foto';

  @override
  String get profilePhotoPromptTitle => 'Adicione uma foto de perfil';

  @override
  String get profilePhotoPromptBody =>
      'Ajuda a personalizar a sua conta. Pode alterar mais tarde nas definições de perfil.';

  @override
  String get profilePhotoPromptLater => 'Agora não';

  @override
  String get profilePhotoUploadError =>
      'Não foi possível enviar a foto. Tente novamente.';

  @override
  String get profilePhotoSizeError =>
      'A imagem é demasiado grande (máx. 5 MB).';

  @override
  String get profilePhotoTypeError => 'Use JPEG ou PNG.';

  @override
  String get profilePhotoRemoveMessage => 'A foto será removida da sua conta.';

  @override
  String get bankSection => 'CONTA DE RECEBIMENTO';

  @override
  String get bankNotStartedDesc =>
      'Toque em Configurar para criar a conta Connect e preencher dados bancários no formulário seguro da Stripe.';

  @override
  String get bankConfigureButton => 'Configurar agora';

  @override
  String get bankPendingDesc =>
      'Sua conta foi criada, mas algumas informações ainda são necessárias para começar a receber:';

  @override
  String get bankContinueButton => 'Continuar cadastro';

  @override
  String get bankActivePaymentInfo =>
      'Pagamentos são depositados em até 2 dias úteis após cada fase ser validada pelo cliente.';

  @override
  String get bankUpdateButton => 'Atualizar dados bancários';

  @override
  String get bankRestrictedDefault =>
      'Há pendências bloqueando os recebimentos.';

  @override
  String get bankResolveButton => 'Resolver pendências';

  @override
  String get bankStatusActive => 'Ativo';

  @override
  String get bankStatusPending => 'Em verificação';

  @override
  String get bankStatusRestricted => 'Suspenso';

  @override
  String get bankStatusNotConfigured => 'Não configurado';

  @override
  String get bankAccountDefault => 'Conta bancária';

  @override
  String get bankOnboardingError =>
      'Não foi possível abrir o link de onboarding';

  @override
  String get bankRetryButton => 'Tentar novamente';

  @override
  String bankStatusError(String error) {
    return 'Erro ao verificar status: $error';
  }

  @override
  String get bankReqFullName => 'Nome completo';

  @override
  String get bankReqBirthDate => 'Data de nascimento';

  @override
  String get bankReqIdDocument => 'Documento de identidade';

  @override
  String get bankReqAddress => 'Endereço residencial';

  @override
  String get bankReqBankData => 'Dados bancários (IBAN ou conta)';

  @override
  String get bankReqStripeTerms => 'Aceitar termos da Stripe';

  @override
  String get bankReqProfile => 'Perfil profissional';

  @override
  String get bankStripeDisabledPastDue =>
      'Faltam informações ou há dados em atraso na sua conta. Conclua o cadastro na Stripe para voltar a receber.';

  @override
  String get bankStripeDisabledPendingVerification =>
      'A Stripe está a verificar os seus dados. Volte mais tarde ou complete o que pedirem no formulário.';

  @override
  String get bankStripeDisabledUnderReview =>
      'A sua conta está em análise. Aguarde ou atualize os dados se a Stripe pedir.';

  @override
  String get bankStripeDisabledRejected =>
      'A conta de pagamentos não foi aceite pela Stripe. Contacte o suporte OX se precisar de ajuda.';

  @override
  String get bankReqProductDescription =>
      'Descrição da atividade ou dos serviços';

  @override
  String get bankReqBusinessType => 'Tipo de negócio (individual ou empresa)';

  @override
  String get bankReqRepresentativeDetails => 'Dados do representante legal';

  @override
  String get bankReqRepresentativeAddress => 'Morada do representante';

  @override
  String get bankReqCompanyInfo => 'Dados da empresa';

  @override
  String get bankReqContactEmailPhone => 'Email ou telefone de contacto';

  @override
  String get bankReqWebsiteOrSocial => 'Site ou presença online do negócio';

  @override
  String get bankReqAdditionalVerification =>
      'Documento ou verificação extra pedida pela Stripe';

  @override
  String get bankReqFallbackStripeForm =>
      'Informação em falta — complete no formulário seguro da Stripe';

  @override
  String get bankConnectBrowserHint =>
      'Abre o fluxo da Stripe no navegador. Ao terminar, volte a este app para atualizar o estado da conta.';

  @override
  String get stripeConnectBannerMessage =>
      'Conta de pagamentos incompleta. Conclua no perfil para receber transferências.';

  @override
  String get stripeConnectBannerCta => 'Ir ao perfil';

  @override
  String get notifUserWelcomeTitle => 'Bem-vindo ao OX Field Service';

  @override
  String get notifUserWelcomeBody => 'Sua conta foi criada com sucesso.';

  @override
  String get notifWorkerInvitedTitle => 'Convite para projeto';

  @override
  String notifWorkerInvitedBody(String projectTitle) {
    return 'Você foi selecionado para o projeto \"$projectTitle\".';
  }

  @override
  String get notifWorkerAssignedTitle => 'Atribuição confirmada';

  @override
  String notifWorkerAssignedBody(String projectTitle) {
    return 'Você está atribuído ao projeto \"$projectTitle\".';
  }

  @override
  String get notifContractCreatedTitle => 'Novo contrato';

  @override
  String notifContractCreatedBody(String projectTitle) {
    return 'Você foi atribuído ao projeto \"$projectTitle\". Assine o contrato para continuar.';
  }

  @override
  String get notifContractSignedWorkerTitle => 'Contrato assinado';

  @override
  String notifContractSignedWorkerBody(String projectTitle) {
    return 'Você assinou o contrato do projeto \"$projectTitle\".';
  }

  @override
  String get notifEscrowHeldTitle => 'Pagamento em escrow';

  @override
  String notifEscrowHeldBody(String projectTitle) {
    return 'O valor do projeto \"$projectTitle\" está retido em escrow.';
  }

  @override
  String get notifProjectActivatedTitle => 'Projeto ativo';

  @override
  String notifProjectActivatedBody(String projectTitle) {
    return 'O projeto \"$projectTitle\" está em andamento.';
  }

  @override
  String get notifPhaseStartedTitle => 'Fase iniciada';

  @override
  String notifPhaseStartedBody(String phaseName, String projectTitle) {
    return 'A fase \"$phaseName\" do projeto \"$projectTitle\" foi iniciada.';
  }

  @override
  String get notifPhaseValidatedWorkerTitle => 'Fase aprovada';

  @override
  String notifPhaseValidatedWorkerBody(String phaseName, String projectTitle) {
    return 'Sua fase \"$phaseName\" foi aprovada em \"$projectTitle\".';
  }

  @override
  String get notifPhaseRejectedWorkerTitle => 'Fase rejeitada';

  @override
  String notifPhaseRejectedWorkerBody(String phaseName, String projectTitle) {
    return 'A fase \"$phaseName\" de \"$projectTitle\" foi rejeitada e precisa de ajustes.';
  }

  @override
  String get notifPaymentTransferredWorkerTitle => 'Transferência recebida';

  @override
  String notifPaymentTransferredWorkerBody(String amount, String projectTitle) {
    return 'Foi creditado € $amount no projeto \"$projectTitle\".';
  }

  @override
  String get notifEscrowReleasedWorkerTitle => 'Pagamento liberado';

  @override
  String notifEscrowReleasedWorkerBody(String projectTitle) {
    return 'O pagamento do projeto \"$projectTitle\" foi liberado.';
  }

  @override
  String get notifProjectClosedTitle => 'Projeto encerrado';

  @override
  String notifProjectClosedBody(String projectTitle) {
    return 'O projeto \"$projectTitle\" foi encerrado.';
  }

  @override
  String get notifWorkerRatedTitle => 'Nova avaliação';

  @override
  String notifWorkerRatedBody(String score, String projectTitle) {
    return 'Você recebeu nota $score no projeto \"$projectTitle\".';
  }

  @override
  String get notifProjectCreatedClientTitle => 'Projeto criado';

  @override
  String notifProjectCreatedClientBody(String projectTitle) {
    return 'O projeto \"$projectTitle\" foi criado.';
  }

  @override
  String get notifProjectCreatedAdminTitle => 'Novo projeto';

  @override
  String notifProjectCreatedAdminBody(String projectTitle) {
    return 'O cliente criou o projeto \"$projectTitle\".';
  }

  @override
  String get notifProjectInValidationTitle => 'Projeto em validação';

  @override
  String notifProjectInValidationBody(String projectTitle) {
    return '\"$projectTitle\" foi enviado para validação.';
  }

  @override
  String get notifProjectMatchedTitle => 'Projeto em andamento';

  @override
  String notifProjectMatchedBody(String projectTitle) {
    return '$projectTitle está em andamento e aguarda execução.';
  }

  @override
  String get notifProjectClosingTitle => 'Projeto em encerramento';

  @override
  String notifProjectClosingBody(String projectTitle) {
    return 'Todas as fases de \"$projectTitle\" foram validadas. Encerramento em curso.';
  }

  @override
  String get notifProjectRejectedTitle => 'Projeto rejeitado';

  @override
  String notifProjectRejectedBody(String projectTitle) {
    return 'O projeto \"$projectTitle\" foi rejeitado.';
  }

  @override
  String get notifProjectUpdatedGenericTitle => 'Projeto atualizado';

  @override
  String notifProjectUpdatedGenericBody(String projectTitle) {
    return 'O status do projeto \"$projectTitle\" mudou.';
  }

  @override
  String get notifPhaseEvidenceUploadedClientTitle => 'Novas atualizações';

  @override
  String notifPhaseEvidenceUploadedClientBody(
      String workerName, String phaseName, String projectTitle) {
    return '$workerName enviou atualizações em $phaseName.';
  }

  @override
  String get notifPhaseEvidenceUploadedAdminTitle => 'Novas atualizações';

  @override
  String notifPhaseEvidenceUploadedAdminBody(
      String workerName, String projectTitle, String phaseName) {
    return '$workerName enviou atualizações em $phaseName.';
  }

  @override
  String get notifPhaseUnderReviewClientTitle => 'Fase em revisão';

  @override
  String notifPhaseUnderReviewClientBody(
      String phaseName, String projectTitle) {
    return 'A fase \"$phaseName\" de \"$projectTitle\" está aguardando sua validação.';
  }

  @override
  String get notifPhaseValidatedClientTitle => 'Fase validada';

  @override
  String notifPhaseValidatedClientBody(String phaseName, String projectTitle) {
    return 'A fase \"$phaseName\" do projeto \"$projectTitle\" foi validada.';
  }

  @override
  String get notifPhaseRejectedClientTitle => 'Rejeição registrada';

  @override
  String notifPhaseRejectedClientBody(String phaseName, String projectTitle) {
    return 'A fase \"$phaseName\" foi marcada como rejeitada no projeto \"$projectTitle\".';
  }

  @override
  String get notifContractSignedClientTitle => 'Contrato assinado';

  @override
  String notifContractSignedClientBody(String projectTitle) {
    return 'O contrato do projeto \"$projectTitle\" foi assinado pelo trabalhador.';
  }

  @override
  String get notifContractSignedAdminTitle => 'Contrato assinado';

  @override
  String notifContractSignedAdminBody(String projectTitle) {
    return 'Projeto \"$projectTitle\" — contrato assinado.';
  }

  @override
  String get notifEscrowReleasedClientTitle => 'Pagamento concluído';

  @override
  String notifEscrowReleasedClientBody(String projectTitle) {
    return 'O pagamento do projeto \"$projectTitle\" foi transferido com sucesso.';
  }

  @override
  String get notifPaymentTransferredAdminTitle => 'Pagamento transferido';

  @override
  String notifPaymentTransferredAdminBody(String projectTitle) {
    return 'Projeto \"$projectTitle\" — transferência ao trabalhador registrada.';
  }

  @override
  String get notifPaymentFailedTitle => 'Falha no pagamento';

  @override
  String notifPaymentFailedBody(String projectTitle) {
    return 'Não foi possível concluir o pagamento do projeto \"$projectTitle\".';
  }

  @override
  String get notifPaymentFailedAdminTitle => 'Falha no pagamento';

  @override
  String notifPaymentFailedAdminBody(String projectTitle) {
    return 'Projeto \"$projectTitle\" — pagamento falhou.';
  }

  @override
  String get offlineBanner => 'Modo offline';

  @override
  String pendingActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ações pendentes',
      one: '1 ação pendente',
    );
    return '$_temp0';
  }

  @override
  String failedActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falhas',
      one: '1 falha',
    );
    return '$_temp0';
  }

  @override
  String staleDataAt(String time) {
    return 'Cache offline de $time';
  }

  @override
  String get outboxTrayTitle => 'Sincronização';

  @override
  String get outboxRetry => 'Tentar agora';

  @override
  String get outboxDiscard => 'Descartar';

  @override
  String get outboxFailedPermanent => 'Falha permanente';

  @override
  String get actionEnqueuedOffline => 'Ação colocada na fila offline';

  @override
  String get navProjects => 'Projetos';

  @override
  String get commonClear => 'Limpar';

  @override
  String get commonSeeAll => 'Ver tudo';

  @override
  String get loginWelcomeBack => 'Bem-vindo de volta';

  @override
  String get registerSubtitle => 'Crie sua conta de trabalhador';

  @override
  String get languageSelectorTitle => 'Idioma';

  @override
  String get homeGreetingMorning => 'Bom dia';

  @override
  String get homeGreetingAfternoon => 'Boa tarde';

  @override
  String get homeGreetingEvening => 'Boa noite';

  @override
  String get homeHeaderSubtitle => 'Veja seus projetos de hoje';

  @override
  String get homeQuickActionMyProjects => 'Meus Projetos';

  @override
  String get homeQuickActionMap => 'Mapa';

  @override
  String get workerMapTitle => 'Mapa de projetos';

  @override
  String get workerMapEmpty =>
      'Nenhum projeto com endereco para mostrar no mapa.';

  @override
  String workerMapGeocodeWarning(int count) {
    return '$count projeto(s) nao puderam ser colocados no mapa.';
  }

  @override
  String get workerMapLocationPermissionDenied =>
      'E preciso permitir a localizacao para centrar o mapa na sua posicao.';

  @override
  String get homeRecentActivity => 'Atividade Recente';

  @override
  String get homeNoRecentActivity => 'Nenhuma atividade recente';

  @override
  String get homeNoRecentPhotos =>
      'Ainda sem imagens recentes nos teus projetos.';

  @override
  String homeActivityDaysShort(int days) {
    return '${days}d';
  }

  @override
  String get homeMyWork => 'Meu Trabalho';

  @override
  String get homeFilterRecent => 'Recentes';

  @override
  String get homeFilterActive => 'Ativos';

  @override
  String get homeFilterFavorites => 'Fases';

  @override
  String get homeDateFilterAll => 'Todos os dias';

  @override
  String get homeDateFilterToday => 'Hoje';

  @override
  String get homeDateFilterTomorrow => 'Amanhã';

  @override
  String get homeDateFilterPhaseless => 'Sem Fases';

  @override
  String get homeOpenExecution => 'Abrir execução';

  @override
  String get homeNoPhaselessProjects => 'Nenhum projeto sem fases';

  @override
  String get homeNoPhaselessProjectsSubtitle =>
      'Todos os seus projetos têm fases configuradas';

  @override
  String get homeNoAssignedProjectTitle => 'Nenhum projeto atribuido ainda';

  @override
  String get homeNoAssignedProjectSubtitle =>
      'Quando um projeto for atribuido, ele aparecera aqui.';

  @override
  String get homeNoProjectFound => 'Nenhum projeto encontrado';

  @override
  String get homeNoProjectFoundSubtitle =>
      'Projetos atribuídos a você aparecerão aqui';

  @override
  String get homeSeeAll => 'Ver tudo';

  @override
  String get homeTeamSectionTitle => 'Minha equipe';

  @override
  String get homeTeamMembersLabel => 'Membros';

  @override
  String get homeTeamProjectsLabel => 'Projetos';

  @override
  String get homeTeamEmpty =>
      'Sem equipe ou ainda sem projeto em comum com os colegas.';

  @override
  String get homeTeamYou => 'Você';

  @override
  String get homeTeamNoSharedProjects =>
      'Ainda não há projetos com atribuição desta equipa.';

  @override
  String get homeProjectPeersTitle => 'Colegas nos teus projetos';

  @override
  String get homeCrewGroupsTitle => 'Grupos (crew)';

  @override
  String get projectsTitle => 'Projetos';

  @override
  String get projectsSearchHint => 'Buscar projetos...';

  @override
  String get projectsFilterAll => 'Todos';

  @override
  String get projectsFilterActive => 'Ativos';

  @override
  String get projectsFilterCompleted => 'Concluídos';

  @override
  String get projectsUnavailableTitle => 'Nenhum projeto disponivel agora';

  @override
  String get projectsUnavailableSubtitle =>
      'Quando houver projetos para voce, eles aparecerao aqui.';

  @override
  String get projectsLoadFailedTitle => 'Nao foi possivel carregar projetos';

  @override
  String get projectsEmptyTitle => 'Nenhum projeto';

  @override
  String get projectsEmptySubtitle => 'Seus projetos atribuídos aparecem aqui';

  @override
  String projectsNoResults(String query) {
    return 'Nenhum resultado para \"$query\"';
  }

  @override
  String get projectsStatusSign => 'Assinar';

  @override
  String get projectsStatusActive => 'Ativo';

  @override
  String get projectsRoleLead => 'Líder';

  @override
  String get projectsRoleField => 'Campo';

  @override
  String get projectsTeamLabel => 'Equipe';

  @override
  String projectsPhasesProgress(int done, int total) {
    return '$done/$total fases';
  }

  @override
  String get projectStatusAwaiting => 'Aguardando';

  @override
  String get projectStatusClosing => 'Encerrando';

  @override
  String get projectStatusClosed => 'Encerrado';

  @override
  String get cameraTitle => 'Câmera';

  @override
  String get cameraChooseModeHint =>
      'Escolha o modo abaixo para abrir a câmera';

  @override
  String get cameraVideoMode => 'Vídeo';

  @override
  String cameraCaptureError(String error) {
    return 'Erro ao capturar: $error';
  }

  @override
  String get cameraNoActivePhase =>
      'Nenhuma fase ativa encontrada. Abra um projeto primeiro.';

  @override
  String get cameraNoActivePhaseShort => 'Nenhuma fase ativa';

  @override
  String cameraAddedToPhase(String phaseName) {
    return 'Adicionado à fase \"$phaseName\"';
  }

  @override
  String get cameraPreviewTitle => 'Pré-visualização';

  @override
  String get cameraCapturedVideo => 'Vídeo capturado';

  @override
  String get cameraAiCaptionHint =>
      'Legenda IA gerada automaticamente após o envio para revisão.';

  @override
  String get cameraPhaseLoading => 'A carregar fase…';

  @override
  String get cameraTargetPhaseLabel => 'Enviar para a fase';

  @override
  String get phaseStartingAutomatically => 'A iniciar a fase automaticamente…';

  @override
  String cameraActivePhase(String phaseName) {
    return 'Fase ativa: $phaseName';
  }

  @override
  String get cameraDiscard => 'Descartar';

  @override
  String get cameraAddToPhase => 'Adicionar à Fase';

  @override
  String get evidenceCommentsTitle => 'Evidencia';

  @override
  String get evidenceCommentsSaveError =>
      'Nao foi possivel salvar o comentario.';

  @override
  String get evidenceCommentsSendAudioError =>
      'Nao foi possivel enviar o audio.';

  @override
  String get evidenceCommentsDeleteError =>
      'Nao foi possivel excluir o comentario.';

  @override
  String get evidenceCommentsNow => 'agora';

  @override
  String evidenceCommentsMinutesAgo(int minutes) {
    return 'ha $minutes min';
  }

  @override
  String evidenceCommentsHoursAgo(int hours) {
    return 'ha $hours h';
  }

  @override
  String evidenceCommentsLoadError(String error) {
    return 'Erro ao carregar comentarios: $error';
  }

  @override
  String evidenceCommentsCount(int count) {
    return 'Comentarios ($count)';
  }

  @override
  String get evidenceCommentsEmpty => 'Nenhum comentario ainda.';

  @override
  String get evidenceCommentsDeleteAction => 'Excluir comentario';

  @override
  String get evidenceCommentsListenAudio => 'Ouvir audio';

  @override
  String get evidenceCommentsInputHint => 'Adicionar comentario...';

  @override
  String get uploadOpenSettings => 'Configurações';

  @override
  String get uploadEnableLocationHint =>
      'Ative a localização nas configurações para registrar onde a foto foi tirada.';

  @override
  String get uploadGpsFetching => 'Obtendo localização';

  @override
  String get uploadGpsCaptured => 'Localização capturada';

  @override
  String get uploadGpsUnavailable => 'Sem localização';

  @override
  String get uploadOfflineSavedHint =>
      'Ao confirmar, as evidências ficam salvas no aparelho e serão enviadas quando houver internet.';

  @override
  String phaseDraftReady(int photos, int videos) {
    return 'Rascunho pronto: $photos foto(s) e $videos vídeo(s).';
  }

  @override
  String get phaseSelectAtLeastPhotoAndVideo =>
      'Selecione ao menos 1 foto e 1 vídeo.';

  @override
  String get phaseAddPhotoOrVideo => 'Adicionar Foto / Vídeo';

  @override
  String phaseLocalQueueSummary(int total, int photos, int videos) {
    return 'Fila local: $total arquivo(s) • $photos foto(s) • $videos vídeo(s)';
  }

  @override
  String get phaseSignatureDoneTitle => 'Conclusao assinada';

  @override
  String get phaseSignatureTitle => 'Assinatura de conclusao';

  @override
  String get phaseSignatureDoneSubtitle => 'Assinatura registrada com sucesso.';

  @override
  String get phaseSignaturePendingSubtitle =>
      'Marque todo o checklist para liberar a assinatura.';

  @override
  String get phaseSignConclusionAction => 'Assinar conclusao';

  @override
  String get phaseSignSheetTitle => 'Assinar conclusao da fase';

  @override
  String get phaseSignAboveHint => 'Assine acima';

  @override
  String get phaseResponsibleRole => 'Funcao: Responsavel Tecnico';

  @override
  String get phaseEmptySignatureError =>
      'Assinatura vazia. Assine para continuar.';

  @override
  String get phaseSignatureSavedSuccess => 'Assinatura registrada com sucesso';

  @override
  String get phaseConfirmSignatureAction => 'Confirmar assinatura';

  @override
  String get phaseAddContentTitle => 'Adicionar conteúdo';

  @override
  String get phaseAddContentSubtitle =>
      'Escolha capturar com câmera ou selecionar múltiplos arquivos da galeria.';

  @override
  String get phaseCaptureMediaAction => 'Capturar (foto ou vídeo)';

  @override
  String get phaseGalleryMultiSelectAction => 'Galeria (multiseleção)';

  @override
  String phaseQueueUpdated(int total, int photos, int videos) {
    return 'Fila atualizada: +$total arquivo(s) ($photos foto(s), $videos vídeo(s)).';
  }

  @override
  String get cameraSendToProject => 'Enviar ao projeto';

  @override
  String cameraSendBatchToProject(int count) {
    return 'Enviar $count ao projeto';
  }

  @override
  String cameraAddBatchToPhase(int count) {
    return 'Adicionar $count à Fase';
  }

  @override
  String get cameraAddMore => 'Adicionar mais';

  @override
  String get cameraDiscardItem => 'Remover este item';

  @override
  String cameraUploadingProgress(int current, int total) {
    return 'Enviando $current de $total…';
  }

  @override
  String cameraBatchPartial(int success, int failed) {
    return '$success enviados, $failed falharam';
  }

  @override
  String cameraBatchEnqueued(int count) {
    return '$count itens na fila — a enviar em segundo plano';
  }

  @override
  String projectUploadInProgress(int current, int total) {
    return 'A enviar $current de $total…';
  }

  @override
  String projectUploadFailed(int count) {
    return '$count falharam — toque para repetir';
  }

  @override
  String get projectUploadBackground => 'A enviar ficheiros em segundo plano…';

  @override
  String get projectOverviewTabProject => 'Projeto';

  @override
  String get projectOverviewSelectPhaseForMedia =>
      'Toque numa fase abaixo — a câmera envia para a fase selecionada.';

  @override
  String get projectOverviewPhaseCompletedNoMedia =>
      'Esta fase já está concluída. Escolha outra fase.';

  @override
  String get projectOverviewPhaseNoMediaStatus =>
      'Não é possível anexar mídia nesta fase no estado atual.';

  @override
  String get projectOverviewPhaseInvalid =>
      'Esta fase não pertence a este projeto.';

  @override
  String projectOverviewMediaSection(int count) {
    return 'Mídia ($count)';
  }

  @override
  String get projectOverviewMediaEmpty => 'Ainda não há mídia';

  @override
  String get jobTabPhases => 'Fases';

  @override
  String get jobTabActivity => 'Atividade';

  @override
  String get jobTabDocs => 'Docs';

  @override
  String get jobNoPhasesRegistered => 'Nenhuma fase cadastrada';

  @override
  String get jobProjectPhasesSection => 'FASES DO PROJETO';

  @override
  String get jobDocumentsSection => 'DOCUMENTOS';

  @override
  String get jobAddDocument => 'Adicionar documento';

  @override
  String get jobNoDocuments => 'Nenhum documento enviado';

  @override
  String get jobDocumentUploadedSuccess => 'Documento enviado com sucesso';

  @override
  String get jobDocumentTypeContract => 'Contrato';

  @override
  String get jobDocumentTypeInspection => 'Laudo';

  @override
  String get jobDocumentTypeWorkOrder => 'Ordem de serviço';

  @override
  String get jobDocumentTypeOther => 'Outro';

  @override
  String get jobDocumentPreviewTitle => 'Preview';

  @override
  String get nativeCameraNoCameraFound => 'Nenhuma camera encontrada.';

  @override
  String get nativeCameraOpenFailed => 'Nao foi possivel abrir a camera.';

  @override
  String get nativeCameraInitFailed => 'Falha ao inicializar a camera.';

  @override
  String get nativeCameraCapturePhotoError => 'Erro ao capturar foto.';

  @override
  String get nativeCameraDone => 'Concluir';

  @override
  String get nativeCameraBack => 'Voltar';

  @override
  String get timerSectionLabel => 'TEMPO NA OBRA';

  @override
  String get timerStart => 'Iniciar execução';

  @override
  String get timerPause => 'Pausar';

  @override
  String get timerResume => 'Retomar';

  @override
  String get timerComplete => 'Concluir fase';

  @override
  String get timerInsideSite => 'Na obra';

  @override
  String get timerOutsideSite => 'Fora da obra — pausado';

  @override
  String get timerLocationUnknown => 'Localização desconhecida';

  @override
  String get timerStatusIdle => 'Pronto para começar';

  @override
  String get timerStatusRunning => 'A correr';

  @override
  String get timerStatusPausedManual => 'Pausado manualmente';

  @override
  String get timerStatusPausedGeofence => 'Pausado — afastou-se da obra';

  @override
  String get timerStatusClosing => 'A guardar...';

  @override
  String get timerStatusStarting => 'A iniciar...';

  @override
  String get timerPermissionRequired =>
      'Conceder localização SEMPRE para cronometrar';

  @override
  String get timerPermissionGrant => 'Conceder permissão';

  @override
  String timerOfflineQueued(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString eventos por sincronizar',
      one: '1 evento por sincronizar',
    );
    return '$_temp0';
  }

  @override
  String get timerSyncedAllUp => 'Tudo sincronizado';

  @override
  String get timerNoGeofenceConfigured =>
      'Esta obra não tem geofence configurado. Contacte o admin.';

  @override
  String get timerAskAdmin => 'Pedir ao admin';

  @override
  String get timerSegmentsLabel => 'Segmentos';

  @override
  String timerOpenedAt(String time) {
    return 'Iniciado às $time';
  }

  @override
  String get timerStopConfirmTitle => 'Concluir fase?';

  @override
  String get timerStopConfirmBody =>
      'O cronômetro será fechado e a fase passará para revisão. Esta acção não pode ser desfeita.';

  @override
  String get timerStopConfirmAction => 'Concluir fase';

  @override
  String get timerErrorTitle => 'Não foi possível iniciar';

  @override
  String get timerErrorAnotherActive =>
      'Outra fase está activa. Conclua-a antes de iniciar esta.';

  @override
  String get timerGoToActivePhase => 'Ir para fase';

  @override
  String get timerErrorLocationUnavailable =>
      'GPS indisponível. Verifique se a localização está activa.';

  @override
  String get timerErrorNotAuthenticated => 'Sessão expirada. Entre novamente.';

  @override
  String get timerErrorOutsideGeofence =>
      'Você está fora do raio da obra. Aproxime-se para iniciar.';

  @override
  String timerErrorOutsideGeofenceDist(String dist, String max) {
    return 'Você está a $dist m da obra (máx $max m). Aproxime-se para iniciar.';
  }

  @override
  String get timerErrorNotAssigned =>
      'Você não está mais atribuído a esta fase. Fale com o gestor.';

  @override
  String get timerErrorPhaseInvalidStatus =>
      'Esta fase não pode ser iniciada no momento. Atualize a página.';

  @override
  String get errorWrongCredentials =>
      'E-mail ou senha incorretos. Verifique e tente novamente.';

  @override
  String get errorEmailNotConfirmed =>
      'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.';
}
