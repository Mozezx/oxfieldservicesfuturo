// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'OX Inspetor';

  @override
  String get navHome => 'Início';

  @override
  String get navMap => 'Mapa';

  @override
  String get navReviews => 'Revisões';

  @override
  String get navNotifications => 'Notif.';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navActivePhases => 'Em Execução';

  @override
  String get languageSelectorTitle => 'Idioma';

  @override
  String get themeToggleLight => 'Tema Claro';

  @override
  String get themeToggleDark => 'Tema Escuro';

  @override
  String get loginTitle => 'Entrar';

  @override
  String get loginEmailLabel => 'E-mail';

  @override
  String get loginPasswordLabel => 'Senha';

  @override
  String get loginButton => 'Entrar';

  @override
  String get logoutButton => 'Sair';

  @override
  String get errorGeneric => 'Algo deu errado. Tente novamente.';

  @override
  String get errorNoInternet => 'Sem conexão com a internet.';

  @override
  String get errorNotFound => 'Não encontrado.';

  @override
  String get errorUnauthorized => 'Acesso negado.';

  @override
  String get errorServerError => 'Erro no servidor. Tente mais tarde.';

  @override
  String get emptyStateNoReviews => 'Nenhuma revisão pendente.';

  @override
  String get emptyStateNoNotifications => 'Nenhuma notificação.';

  @override
  String get emptyStateNoActivePhases => 'Nenhuma fase em execução no momento.';

  @override
  String get emptyStateNoMapData => 'Sem dados de localização disponíveis.';

  @override
  String get phaseStatusInProgress => 'Em andamento';

  @override
  String get phaseStatusCompleted => 'Concluída';

  @override
  String get phaseStatusPending => 'Pendente';

  @override
  String get activePhasesSectionTitle => 'Fases em Execução';

  @override
  String get activePhasesMapTitle => 'Localização das Fases';

  @override
  String get reviewScreenTitle => 'Revisão de Fase';

  @override
  String get profileScreenTitle => 'Perfil';

  @override
  String get notificationsScreenTitle => 'Notificações';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get markAllRead => 'Marcar todas como lidas';

  @override
  String get qualityControl => 'Controlo de Qualidade';

  @override
  String get pending => 'Pendentes';

  @override
  String get withGps => 'Com GPS';

  @override
  String get allReviewedMessage =>
      'Todas as fases revisadas!\nNenhuma pendência no momento.';

  @override
  String get awaitingReview => 'Aguardando revisão';

  @override
  String seeAll(int count) {
    return 'Ver todas ($count)';
  }

  @override
  String get tabList => 'Lista';

  @override
  String get tabMap => 'Mapa';

  @override
  String get noLocationAvailable => 'Sem localização';

  @override
  String get startedAt => 'Iniciou';

  @override
  String get worker => 'Worker';

  @override
  String get phase => 'Fase';

  @override
  String get project => 'Projeto';

  @override
  String get summary => 'Resumo';

  @override
  String get pendingReviews => 'Revisões Pendentes';

  @override
  String get noPhaseGps => 'Nenhuma fase tem coordenadas GPS';

  @override
  String get cancel => 'Cancelar';

  @override
  String get approve => 'Aprovar';

  @override
  String get reject => 'Rejeitar';

  @override
  String get approvePhaseTitle => 'Aprovar fase?';

  @override
  String get rejectPhaseTitle => 'Rejeitar fase?';

  @override
  String get approvePhaseConfirm =>
      'A fase será marcada como concluída e o worker será notificado.';

  @override
  String get rejectPhaseConfirm =>
      'A fase será devolvida para o worker corrigir com o seu comentário.';

  @override
  String get rejectCommentRequired =>
      'Escreva o motivo da rejeição antes de continuar.';

  @override
  String get approvedSuccess => 'Fase aprovada com sucesso!';

  @override
  String get rejectedSuccess => 'Fase devolvida para correção.';

  @override
  String get inspectorCommentTitle => 'Comentário do inspetor';

  @override
  String get commentNote =>
      'Opcional para aprovação · Obrigatório para rejeição';

  @override
  String get commentHint =>
      'Descreva o que observou ou o motivo da rejeição...';

  @override
  String get noReviewsWaiting => 'Nenhuma fase aguardando revisão';

  @override
  String evidences(int count) {
    return '$count evidência(s)';
  }

  @override
  String get inspectPhase => 'Inspecionar fase';

  @override
  String get mapTitle => 'Mapa de Obras';

  @override
  String get projectsInExecution => 'Projetos em execução';

  @override
  String get seeActivePhases => 'Ver fases ativas';
}
