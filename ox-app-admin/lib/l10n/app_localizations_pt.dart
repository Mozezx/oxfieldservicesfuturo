// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'OX Admin';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navProjects => 'Projetos';

  @override
  String get navWorkers => 'Workers';

  @override
  String get navCrews => 'Equipes';

  @override
  String get navPayments => 'Pagamentos';

  @override
  String get navSettings => 'Config';

  @override
  String get loginTitle => 'OX Admin';

  @override
  String get loginSubtitle => 'Acesse seu painel administrativo';

  @override
  String get email => 'Email';

  @override
  String get password => 'Senha';

  @override
  String get signIn => 'Entrar';

  @override
  String errorAdminSessionValidation(Object code) {
    return 'Falha ao validar sessao admin ($code).';
  }

  @override
  String get errorNoAdminPermission =>
      'Sua conta nao possui permissao de admin.';

  @override
  String get errorRequiredEmail => 'Informe o email';

  @override
  String get errorInvalidEmail => 'Email invalido';

  @override
  String get errorRequiredPassword => 'Informe a senha';

  @override
  String get errorShortPassword => 'Senha muito curta';

  @override
  String get settingsTitle => 'Config';

  @override
  String get language => 'Idioma';

  @override
  String get selectLanguage => 'Selecione o idioma do aplicativo';

  @override
  String get dashboardSummary => 'Resumo';

  @override
  String get dashboardWorkersActive => 'Workers ativos';

  @override
  String get dashboardPendingPayments => 'Pagamentos pendentes';

  @override
  String get dashboardUnread => 'Nao lidas';

  @override
  String get dashboardQuickAccess => 'Acesso rapido';

  @override
  String get dashboardNewProject => 'Novo projeto';

  @override
  String get dashboardSendNotification => 'Enviar notificacao';

  @override
  String get dashboardRecentProjects => 'Projetos recentes';

  @override
  String errorLoadProjects(Object error) {
    return 'Erro ao carregar projetos: $error';
  }

  @override
  String get noRecentProjects => 'Sem projetos recentes.';

  @override
  String get projectsTitle => 'Projetos';

  @override
  String get search => 'Buscar';

  @override
  String get projectsSearchHint => 'Por titulo, id ou local';

  @override
  String statusLabel(Object status) {
    return 'Status: $status';
  }

  @override
  String get quickActions => 'Acoes rapidas';

  @override
  String get inviteClient => 'Convidar cliente';

  @override
  String get projectTitleFallback => 'Projeto';

  @override
  String errorLoadProject(Object error) {
    return 'Erro ao carregar projeto: $error';
  }

  @override
  String get newProject => 'Novo Projeto';

  @override
  String get stepClient => 'Cliente';

  @override
  String get stepProject => 'Projeto';

  @override
  String get stepPhases => 'Fases';

  @override
  String get stepReview => 'Revisao';

  @override
  String get clientLabel => 'Cliente';

  @override
  String get unregistered => 'Nao cadastrado';

  @override
  String get clientName => 'Nome do cliente';

  @override
  String get clientPhone => 'Telefone do cliente';

  @override
  String clientResolved(Object name, Object kind) {
    return 'Cliente: $name ($kind)';
  }

  @override
  String get kindNew => 'novo';

  @override
  String get kindExisting => 'existente';

  @override
  String get searching => 'Buscando...';

  @override
  String get searchClient => 'Buscar cliente';

  @override
  String get title => 'Titulo';

  @override
  String get location => 'Local';

  @override
  String get budget => 'Orcamento';

  @override
  String get deadline => 'Prazo';

  @override
  String get back => 'Voltar';

  @override
  String get next => 'Avancar';

  @override
  String get phaseName => 'Nome da fase';

  @override
  String get amount => 'Valor';

  @override
  String phasesTotalDiffers(Object phasesTotal, Object budget) {
    return 'Total das fases ($phasesTotal) difere do orcamento ($budget).';
  }

  @override
  String get addPhase => 'Adicionar fase';

  @override
  String get review => 'Revisao';

  @override
  String get phases => 'Fases';

  @override
  String get createAndSubmit => 'Criar e enviar';

  @override
  String get disabledSaveDraft => 'Desativado = Salvar rascunho';

  @override
  String get creating => 'Criando...';

  @override
  String get createSubmit => 'Criar e enviar';

  @override
  String get saveDraft => 'Salvar rascunho';

  @override
  String errorLookupClient(Object error) {
    return 'Erro ao buscar/criar cliente: $error';
  }

  @override
  String get workersTitle => 'Workers';

  @override
  String get workersSearchHint => 'Nome, id ou skill';

  @override
  String get all => 'Todos';

  @override
  String get available => 'Disponiveis';

  @override
  String get unavailable => 'Indisponiveis';

  @override
  String get workerAvailableShort => 'Disponivel';

  @override
  String get workerUnavailableShort => 'Indisponivel';

  @override
  String ratingLabel(Object rating) {
    return 'Rating $rating';
  }

  @override
  String errorLoadWorkers(Object error) {
    return 'Erro ao carregar workers: $error';
  }

  @override
  String ratingDetail(Object rating) {
    return 'Rating: $rating';
  }

  @override
  String availabilityDetail(Object value) {
    return 'Disponibilidade: $value';
  }

  @override
  String skillsDetail(Object value) {
    return 'Skills: $value';
  }

  @override
  String get noSkills => 'Sem skills';

  @override
  String errorGeneric(Object error) {
    return 'Erro: $error';
  }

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
  String get paymentsTitle => 'Pagamentos';

  @override
  String get paymentsSearchHint => 'Projeto ou id';

  @override
  String get untitledProject => 'Projeto sem titulo';

  @override
  String errorLoadPayments(Object error) {
    return 'Erro ao carregar pagamentos: $error';
  }

  @override
  String get notificationsTitle => 'Notificacoes';

  @override
  String unreadCount(Object count) {
    return 'Nao lidas: $count';
  }

  @override
  String get markAllRead => 'Marcar todas como lidas';

  @override
  String get markRead => 'Marcar lida';

  @override
  String errorLoadNotifications(Object error) {
    return 'Erro ao carregar notificacoes: $error';
  }

  @override
  String get sendNotificationTitle => 'Enviar Notificacao';

  @override
  String get byRole => 'Por role';

  @override
  String get byUser => 'Por usuario';

  @override
  String get role => 'Role';

  @override
  String get allWorkers => 'Todos workers';

  @override
  String get allClients => 'Todos clients';

  @override
  String get allAdmins => 'Todos admins';

  @override
  String get userEmail => 'Email do usuario';

  @override
  String get notificationType => 'Tipo (NotificationType)';

  @override
  String get messageTitle => 'Titulo';

  @override
  String get messageBody => 'Mensagem';

  @override
  String get sending => 'Enviando...';

  @override
  String get send => 'Enviar';

  @override
  String matchingTitle(Object projectId) {
    return 'Matching #$projectId';
  }

  @override
  String get assign => 'Atribuir';

  @override
  String errorLoadMatching(Object error) {
    return 'Erro ao carregar matching: $error';
  }

  @override
  String get toolsTitle => 'Ferramentas';

  @override
  String get noCategory => 'Sem categoria';

  @override
  String errorLoadTools(Object error) {
    return 'Erro ao carregar tools: $error';
  }

  @override
  String get newTool => 'Nova Tool';

  @override
  String editTool(Object id) {
    return 'Editar Tool #$id';
  }

  @override
  String get toolFormDescription =>
      'Formulario com nome, categoria e upload de imagem.';

  @override
  String get categoriesTitle => 'Categorias';

  @override
  String get categoriesDescription =>
      'CRUD inline de categorias de ferramentas.';

  @override
  String get checkoutsTitle => 'Checkouts';

  @override
  String get checkoutsDescription => 'Ferramentas atualmente com workers.';

  @override
  String get skillsTitle => 'Skills';

  @override
  String errorLoadSkills(Object error) {
    return 'Erro ao carregar skills: $error';
  }

  @override
  String get matchingCurrentTeam => 'Equipe atual';

  @override
  String get matchingAddWorker => 'Adicionar worker';

  @override
  String get matchingRemove => 'Remover';

  @override
  String get matchingRoleLead => 'Lead worker';

  @override
  String get matchingRoleField => 'Field worker';

  @override
  String get matchingRoleSupervisor => 'Supervisor';

  @override
  String get matchingChooseRole => 'Função';

  @override
  String get matchingConfirmAssign => 'Confirmar';

  @override
  String get matchingTeamLocked =>
      'Não é possível alterar a equipe: já há fase em andamento ou concluída.';

  @override
  String get matchingClosedProject =>
      'Projeto encerrado; não é possível alterar atribuições.';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get workerVisibilityTitle => 'Visibilidade de projetos';

  @override
  String get workerVisibilityStandard =>
      'Standard — vê todos os projetos disponíveis';

  @override
  String get workerVisibilityRestricted =>
      'Restricted — apenas projetos atribuídos';

  @override
  String dashboardProjectsNoWorkers(Object count) {
    return '$count projetos ativos sem workers atribuídos';
  }

  @override
  String workerActiveProjectsCount(Object count) {
    return '$count projetos';
  }

  @override
  String get projectsFilterNoWorkers => 'Sem workers';

  @override
  String get crewsTitle => 'Equipes';

  @override
  String get crewsNameLabel => 'Nome';

  @override
  String get crewsDescriptionLabel => 'Descricao (opcional)';

  @override
  String get crewsNewTeam => 'Nova equipe';

  @override
  String get crewsDeleteTeam => 'Eliminar equipe';

  @override
  String crewsDeleteConfirm(Object name) {
    return 'Eliminar a equipe \"$name\"? Esta acao nao pode ser desfeita.';
  }

  @override
  String get crewsEmpty => 'Nenhuma equipe. Crie uma para agrupar workers.';

  @override
  String errorLoadCrews(Object error) {
    return 'Erro ao carregar equipes: $error';
  }

  @override
  String get crewsMembersSection => 'Membros';

  @override
  String get crewsAddMember => 'Adicionar membro';

  @override
  String get crewsNoMembers => 'Sem membros nesta equipe.';

  @override
  String crewsMemberCount(Object count) {
    return '$count membros';
  }

  @override
  String get crewsNoWorkersToAdd => 'Nenhum worker disponivel para adicionar.';

  @override
  String get matchingTabIndividual => 'Worker individual';

  @override
  String get matchingTabCrew => 'Equipe';

  @override
  String get matchingRoleForAll => 'Funcao para todos';

  @override
  String matchingCrewAssignResult(int assigned, int dup, int unavail) {
    return 'Atribuidos: $assigned. Ignorados (ja no projeto): $dup. Ignorados (indisponiveis): $unavail.';
  }

  @override
  String get matchingCrewEmptyHint => 'Crie equipes no separador Equipes.';
}
