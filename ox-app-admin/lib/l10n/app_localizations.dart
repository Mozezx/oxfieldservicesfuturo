import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('nl'),
    Locale('pt')
  ];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'OX Admin'**
  String get appTitle;

  /// No description provided for @navDashboard.
  ///
  /// In pt, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navProjects.
  ///
  /// In pt, this message translates to:
  /// **'Projetos'**
  String get navProjects;

  /// No description provided for @navWorkers.
  ///
  /// In pt, this message translates to:
  /// **'Workers'**
  String get navWorkers;

  /// No description provided for @navCrews.
  ///
  /// In pt, this message translates to:
  /// **'Equipes'**
  String get navCrews;

  /// No description provided for @navPayments.
  ///
  /// In pt, this message translates to:
  /// **'Pagamentos'**
  String get navPayments;

  /// No description provided for @navSettings.
  ///
  /// In pt, this message translates to:
  /// **'Config'**
  String get navSettings;

  /// No description provided for @loginTitle.
  ///
  /// In pt, this message translates to:
  /// **'OX Admin'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Acesse seu painel administrativo'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In pt, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get signIn;

  /// No description provided for @errorAdminSessionValidation.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao validar sessao admin ({code}).'**
  String errorAdminSessionValidation(Object code);

  /// No description provided for @errorNoAdminPermission.
  ///
  /// In pt, this message translates to:
  /// **'Sua conta nao possui permissao de admin.'**
  String get errorNoAdminPermission;

  /// No description provided for @errorRequiredEmail.
  ///
  /// In pt, this message translates to:
  /// **'Informe o email'**
  String get errorRequiredEmail;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In pt, this message translates to:
  /// **'Email invalido'**
  String get errorInvalidEmail;

  /// No description provided for @errorRequiredPassword.
  ///
  /// In pt, this message translates to:
  /// **'Informe a senha'**
  String get errorRequiredPassword;

  /// No description provided for @errorShortPassword.
  ///
  /// In pt, this message translates to:
  /// **'Senha muito curta'**
  String get errorShortPassword;

  /// No description provided for @settingsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Config'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Selecione o idioma do aplicativo'**
  String get selectLanguage;

  /// No description provided for @dashboardSummary.
  ///
  /// In pt, this message translates to:
  /// **'Resumo'**
  String get dashboardSummary;

  /// No description provided for @dashboardWorkersActive.
  ///
  /// In pt, this message translates to:
  /// **'Workers ativos'**
  String get dashboardWorkersActive;

  /// No description provided for @dashboardPendingPayments.
  ///
  /// In pt, this message translates to:
  /// **'Pagamentos pendentes'**
  String get dashboardPendingPayments;

  /// No description provided for @dashboardUnread.
  ///
  /// In pt, this message translates to:
  /// **'Nao lidas'**
  String get dashboardUnread;

  /// No description provided for @dashboardQuickAccess.
  ///
  /// In pt, this message translates to:
  /// **'Acesso rapido'**
  String get dashboardQuickAccess;

  /// No description provided for @dashboardNewProject.
  ///
  /// In pt, this message translates to:
  /// **'Novo projeto'**
  String get dashboardNewProject;

  /// No description provided for @dashboardSendNotification.
  ///
  /// In pt, this message translates to:
  /// **'Enviar notificacao'**
  String get dashboardSendNotification;

  /// No description provided for @dashboardRecentProjects.
  ///
  /// In pt, this message translates to:
  /// **'Projetos recentes'**
  String get dashboardRecentProjects;

  /// No description provided for @errorLoadProjects.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar projetos: {error}'**
  String errorLoadProjects(Object error);

  /// No description provided for @noRecentProjects.
  ///
  /// In pt, this message translates to:
  /// **'Sem projetos recentes.'**
  String get noRecentProjects;

  /// No description provided for @projectsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projetos'**
  String get projectsTitle;

  /// No description provided for @search.
  ///
  /// In pt, this message translates to:
  /// **'Buscar'**
  String get search;

  /// No description provided for @projectsSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Por titulo, id ou local'**
  String get projectsSearchHint;

  /// No description provided for @statusLabel.
  ///
  /// In pt, this message translates to:
  /// **'Status: {status}'**
  String statusLabel(Object status);

  /// No description provided for @quickActions.
  ///
  /// In pt, this message translates to:
  /// **'Acoes rapidas'**
  String get quickActions;

  /// No description provided for @inviteClient.
  ///
  /// In pt, this message translates to:
  /// **'Convidar cliente'**
  String get inviteClient;

  /// No description provided for @projectTitleFallback.
  ///
  /// In pt, this message translates to:
  /// **'Projeto'**
  String get projectTitleFallback;

  /// No description provided for @errorLoadProject.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar projeto: {error}'**
  String errorLoadProject(Object error);

  /// No description provided for @newProject.
  ///
  /// In pt, this message translates to:
  /// **'Novo Projeto'**
  String get newProject;

  /// No description provided for @stepClient.
  ///
  /// In pt, this message translates to:
  /// **'Cliente'**
  String get stepClient;

  /// No description provided for @stepProject.
  ///
  /// In pt, this message translates to:
  /// **'Projeto'**
  String get stepProject;

  /// No description provided for @stepPhases.
  ///
  /// In pt, this message translates to:
  /// **'Fases'**
  String get stepPhases;

  /// No description provided for @stepReview.
  ///
  /// In pt, this message translates to:
  /// **'Revisao'**
  String get stepReview;

  /// No description provided for @clientLabel.
  ///
  /// In pt, this message translates to:
  /// **'Cliente'**
  String get clientLabel;

  /// No description provided for @unregistered.
  ///
  /// In pt, this message translates to:
  /// **'Nao cadastrado'**
  String get unregistered;

  /// No description provided for @clientName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do cliente'**
  String get clientName;

  /// No description provided for @clientPhone.
  ///
  /// In pt, this message translates to:
  /// **'Telefone do cliente'**
  String get clientPhone;

  /// No description provided for @clientResolved.
  ///
  /// In pt, this message translates to:
  /// **'Cliente: {name} ({kind})'**
  String clientResolved(Object name, Object kind);

  /// No description provided for @kindNew.
  ///
  /// In pt, this message translates to:
  /// **'novo'**
  String get kindNew;

  /// No description provided for @kindExisting.
  ///
  /// In pt, this message translates to:
  /// **'existente'**
  String get kindExisting;

  /// No description provided for @searching.
  ///
  /// In pt, this message translates to:
  /// **'Buscando...'**
  String get searching;

  /// No description provided for @searchClient.
  ///
  /// In pt, this message translates to:
  /// **'Buscar cliente'**
  String get searchClient;

  /// No description provided for @title.
  ///
  /// In pt, this message translates to:
  /// **'Titulo'**
  String get title;

  /// No description provided for @location.
  ///
  /// In pt, this message translates to:
  /// **'Local'**
  String get location;

  /// No description provided for @budget.
  ///
  /// In pt, this message translates to:
  /// **'Orcamento'**
  String get budget;

  /// No description provided for @deadline.
  ///
  /// In pt, this message translates to:
  /// **'Prazo'**
  String get deadline;

  /// No description provided for @back.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get back;

  /// No description provided for @next.
  ///
  /// In pt, this message translates to:
  /// **'Avancar'**
  String get next;

  /// No description provided for @phaseName.
  ///
  /// In pt, this message translates to:
  /// **'Nome da fase'**
  String get phaseName;

  /// No description provided for @amount.
  ///
  /// In pt, this message translates to:
  /// **'Valor'**
  String get amount;

  /// No description provided for @phasesTotalDiffers.
  ///
  /// In pt, this message translates to:
  /// **'Total das fases ({phasesTotal}) difere do orcamento ({budget}).'**
  String phasesTotalDiffers(Object phasesTotal, Object budget);

  /// No description provided for @addPhase.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar fase'**
  String get addPhase;

  /// No description provided for @review.
  ///
  /// In pt, this message translates to:
  /// **'Revisao'**
  String get review;

  /// No description provided for @phases.
  ///
  /// In pt, this message translates to:
  /// **'Fases'**
  String get phases;

  /// No description provided for @createAndSubmit.
  ///
  /// In pt, this message translates to:
  /// **'Criar e enviar'**
  String get createAndSubmit;

  /// No description provided for @disabledSaveDraft.
  ///
  /// In pt, this message translates to:
  /// **'Desativado = Salvar rascunho'**
  String get disabledSaveDraft;

  /// No description provided for @creating.
  ///
  /// In pt, this message translates to:
  /// **'Criando...'**
  String get creating;

  /// No description provided for @createSubmit.
  ///
  /// In pt, this message translates to:
  /// **'Criar e enviar'**
  String get createSubmit;

  /// No description provided for @saveDraft.
  ///
  /// In pt, this message translates to:
  /// **'Salvar rascunho'**
  String get saveDraft;

  /// No description provided for @errorLookupClient.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao buscar/criar cliente: {error}'**
  String errorLookupClient(Object error);

  /// No description provided for @workersTitle.
  ///
  /// In pt, this message translates to:
  /// **'Workers'**
  String get workersTitle;

  /// No description provided for @workersSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Nome, id ou skill'**
  String get workersSearchHint;

  /// No description provided for @all.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get all;

  /// No description provided for @available.
  ///
  /// In pt, this message translates to:
  /// **'Disponiveis'**
  String get available;

  /// No description provided for @unavailable.
  ///
  /// In pt, this message translates to:
  /// **'Indisponiveis'**
  String get unavailable;

  /// No description provided for @workerAvailableShort.
  ///
  /// In pt, this message translates to:
  /// **'Disponivel'**
  String get workerAvailableShort;

  /// No description provided for @workerUnavailableShort.
  ///
  /// In pt, this message translates to:
  /// **'Indisponivel'**
  String get workerUnavailableShort;

  /// No description provided for @ratingLabel.
  ///
  /// In pt, this message translates to:
  /// **'Rating {rating}'**
  String ratingLabel(Object rating);

  /// No description provided for @errorLoadWorkers.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar workers: {error}'**
  String errorLoadWorkers(Object error);

  /// No description provided for @ratingDetail.
  ///
  /// In pt, this message translates to:
  /// **'Rating: {rating}'**
  String ratingDetail(Object rating);

  /// No description provided for @availabilityDetail.
  ///
  /// In pt, this message translates to:
  /// **'Disponibilidade: {value}'**
  String availabilityDetail(Object value);

  /// No description provided for @skillsDetail.
  ///
  /// In pt, this message translates to:
  /// **'Skills: {value}'**
  String skillsDetail(Object value);

  /// No description provided for @noSkills.
  ///
  /// In pt, this message translates to:
  /// **'Sem skills'**
  String get noSkills;

  /// No description provided for @errorGeneric.
  ///
  /// In pt, this message translates to:
  /// **'Erro: {error}'**
  String errorGeneric(Object error);

  /// No description provided for @errorOffline.
  ///
  /// In pt, this message translates to:
  /// **'Sem internet. Verifique sua conexão e tente novamente.'**
  String get errorOffline;

  /// No description provided for @errorTimeout.
  ///
  /// In pt, this message translates to:
  /// **'A conexão demorou mais que o esperado. Tente novamente.'**
  String get errorTimeout;

  /// No description provided for @errorServerUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Serviço temporariamente indisponível. Tente novamente.'**
  String get errorServerUnavailable;

  /// No description provided for @errorApiFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir a ação agora. Tente novamente.'**
  String get errorApiFailed;

  /// No description provided for @errorUnauthorized.
  ///
  /// In pt, this message translates to:
  /// **'Sua sessão expirou. Entre novamente para continuar.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In pt, this message translates to:
  /// **'Você não tem permissão para realizar esta ação.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Não encontramos o recurso solicitado.'**
  String get errorNotFound;

  /// No description provided for @errorTryAgain.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get errorTryAgain;

  /// No description provided for @paymentsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamentos'**
  String get paymentsTitle;

  /// No description provided for @paymentsSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Projeto ou id'**
  String get paymentsSearchHint;

  /// No description provided for @untitledProject.
  ///
  /// In pt, this message translates to:
  /// **'Projeto sem titulo'**
  String get untitledProject;

  /// No description provided for @errorLoadPayments.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar pagamentos: {error}'**
  String errorLoadPayments(Object error);

  /// No description provided for @notificationsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Notificacoes'**
  String get notificationsTitle;

  /// No description provided for @unreadCount.
  ///
  /// In pt, this message translates to:
  /// **'Nao lidas: {count}'**
  String unreadCount(Object count);

  /// No description provided for @markAllRead.
  ///
  /// In pt, this message translates to:
  /// **'Marcar todas como lidas'**
  String get markAllRead;

  /// No description provided for @markRead.
  ///
  /// In pt, this message translates to:
  /// **'Marcar lida'**
  String get markRead;

  /// No description provided for @errorLoadNotifications.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar notificacoes: {error}'**
  String errorLoadNotifications(Object error);

  /// No description provided for @sendNotificationTitle.
  ///
  /// In pt, this message translates to:
  /// **'Enviar Notificacao'**
  String get sendNotificationTitle;

  /// No description provided for @byRole.
  ///
  /// In pt, this message translates to:
  /// **'Por role'**
  String get byRole;

  /// No description provided for @byUser.
  ///
  /// In pt, this message translates to:
  /// **'Por usuario'**
  String get byUser;

  /// No description provided for @role.
  ///
  /// In pt, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @allWorkers.
  ///
  /// In pt, this message translates to:
  /// **'Todos workers'**
  String get allWorkers;

  /// No description provided for @allClients.
  ///
  /// In pt, this message translates to:
  /// **'Todos clients'**
  String get allClients;

  /// No description provided for @allAdmins.
  ///
  /// In pt, this message translates to:
  /// **'Todos admins'**
  String get allAdmins;

  /// No description provided for @userEmail.
  ///
  /// In pt, this message translates to:
  /// **'Email do usuario'**
  String get userEmail;

  /// No description provided for @notificationType.
  ///
  /// In pt, this message translates to:
  /// **'Tipo (NotificationType)'**
  String get notificationType;

  /// No description provided for @messageTitle.
  ///
  /// In pt, this message translates to:
  /// **'Titulo'**
  String get messageTitle;

  /// No description provided for @messageBody.
  ///
  /// In pt, this message translates to:
  /// **'Mensagem'**
  String get messageBody;

  /// No description provided for @sending.
  ///
  /// In pt, this message translates to:
  /// **'Enviando...'**
  String get sending;

  /// No description provided for @send.
  ///
  /// In pt, this message translates to:
  /// **'Enviar'**
  String get send;

  /// No description provided for @matchingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Matching #{projectId}'**
  String matchingTitle(Object projectId);

  /// No description provided for @assign.
  ///
  /// In pt, this message translates to:
  /// **'Atribuir'**
  String get assign;

  /// No description provided for @errorLoadMatching.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar matching: {error}'**
  String errorLoadMatching(Object error);

  /// No description provided for @toolsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas'**
  String get toolsTitle;

  /// No description provided for @noCategory.
  ///
  /// In pt, this message translates to:
  /// **'Sem categoria'**
  String get noCategory;

  /// No description provided for @errorLoadTools.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar tools: {error}'**
  String errorLoadTools(Object error);

  /// No description provided for @newTool.
  ///
  /// In pt, this message translates to:
  /// **'Nova Tool'**
  String get newTool;

  /// No description provided for @editTool.
  ///
  /// In pt, this message translates to:
  /// **'Editar Tool #{id}'**
  String editTool(Object id);

  /// No description provided for @toolFormDescription.
  ///
  /// In pt, this message translates to:
  /// **'Formulario com nome, categoria e upload de imagem.'**
  String get toolFormDescription;

  /// No description provided for @categoriesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Categorias'**
  String get categoriesTitle;

  /// No description provided for @categoriesDescription.
  ///
  /// In pt, this message translates to:
  /// **'CRUD inline de categorias de ferramentas.'**
  String get categoriesDescription;

  /// No description provided for @checkoutsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Checkouts'**
  String get checkoutsTitle;

  /// No description provided for @checkoutsDescription.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas atualmente com workers.'**
  String get checkoutsDescription;

  /// No description provided for @skillsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Skills'**
  String get skillsTitle;

  /// No description provided for @errorLoadSkills.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar skills: {error}'**
  String errorLoadSkills(Object error);

  /// No description provided for @matchingCurrentTeam.
  ///
  /// In pt, this message translates to:
  /// **'Equipe atual'**
  String get matchingCurrentTeam;

  /// No description provided for @matchingAddWorker.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar worker'**
  String get matchingAddWorker;

  /// No description provided for @matchingRemove.
  ///
  /// In pt, this message translates to:
  /// **'Remover'**
  String get matchingRemove;

  /// No description provided for @matchingRoleLead.
  ///
  /// In pt, this message translates to:
  /// **'Lead worker'**
  String get matchingRoleLead;

  /// No description provided for @matchingRoleField.
  ///
  /// In pt, this message translates to:
  /// **'Field worker'**
  String get matchingRoleField;

  /// No description provided for @matchingRoleSupervisor.
  ///
  /// In pt, this message translates to:
  /// **'Supervisor'**
  String get matchingRoleSupervisor;

  /// No description provided for @matchingChooseRole.
  ///
  /// In pt, this message translates to:
  /// **'Função'**
  String get matchingChooseRole;

  /// No description provided for @matchingConfirmAssign.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar'**
  String get matchingConfirmAssign;

  /// No description provided for @matchingTeamLocked.
  ///
  /// In pt, this message translates to:
  /// **'Não é possível alterar a equipe: já há fase em andamento ou concluída.'**
  String get matchingTeamLocked;

  /// No description provided for @matchingClosedProject.
  ///
  /// In pt, this message translates to:
  /// **'Projeto encerrado; não é possível alterar atribuições.'**
  String get matchingClosedProject;

  /// No description provided for @actionCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get actionCancel;

  /// No description provided for @workerVisibilityTitle.
  ///
  /// In pt, this message translates to:
  /// **'Visibilidade de projetos'**
  String get workerVisibilityTitle;

  /// No description provided for @workerVisibilityStandard.
  ///
  /// In pt, this message translates to:
  /// **'Standard — vê todos os projetos disponíveis'**
  String get workerVisibilityStandard;

  /// No description provided for @workerVisibilityRestricted.
  ///
  /// In pt, this message translates to:
  /// **'Restricted — apenas projetos atribuídos'**
  String get workerVisibilityRestricted;

  /// No description provided for @dashboardProjectsNoWorkers.
  ///
  /// In pt, this message translates to:
  /// **'{count} projetos ativos sem workers atribuídos'**
  String dashboardProjectsNoWorkers(Object count);

  /// No description provided for @workerActiveProjectsCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} projetos'**
  String workerActiveProjectsCount(Object count);

  /// No description provided for @projectsFilterNoWorkers.
  ///
  /// In pt, this message translates to:
  /// **'Sem workers'**
  String get projectsFilterNoWorkers;

  /// No description provided for @crewsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Equipes'**
  String get crewsTitle;

  /// No description provided for @crewsNameLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get crewsNameLabel;

  /// No description provided for @crewsDescriptionLabel.
  ///
  /// In pt, this message translates to:
  /// **'Descricao (opcional)'**
  String get crewsDescriptionLabel;

  /// No description provided for @crewsNewTeam.
  ///
  /// In pt, this message translates to:
  /// **'Nova equipe'**
  String get crewsNewTeam;

  /// No description provided for @crewsDeleteTeam.
  ///
  /// In pt, this message translates to:
  /// **'Eliminar equipe'**
  String get crewsDeleteTeam;

  /// No description provided for @crewsDeleteConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Eliminar a equipe \"{name}\"? Esta acao nao pode ser desfeita.'**
  String crewsDeleteConfirm(Object name);

  /// No description provided for @crewsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma equipe. Crie uma para agrupar workers.'**
  String get crewsEmpty;

  /// No description provided for @errorLoadCrews.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar equipes: {error}'**
  String errorLoadCrews(Object error);

  /// No description provided for @crewsMembersSection.
  ///
  /// In pt, this message translates to:
  /// **'Membros'**
  String get crewsMembersSection;

  /// No description provided for @crewsAddMember.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar membro'**
  String get crewsAddMember;

  /// No description provided for @crewsNoMembers.
  ///
  /// In pt, this message translates to:
  /// **'Sem membros nesta equipe.'**
  String get crewsNoMembers;

  /// No description provided for @crewsMemberCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} membros'**
  String crewsMemberCount(Object count);

  /// No description provided for @crewsNoWorkersToAdd.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum worker disponivel para adicionar.'**
  String get crewsNoWorkersToAdd;

  /// No description provided for @matchingTabIndividual.
  ///
  /// In pt, this message translates to:
  /// **'Worker individual'**
  String get matchingTabIndividual;

  /// No description provided for @matchingTabCrew.
  ///
  /// In pt, this message translates to:
  /// **'Equipe'**
  String get matchingTabCrew;

  /// No description provided for @matchingRoleForAll.
  ///
  /// In pt, this message translates to:
  /// **'Funcao para todos'**
  String get matchingRoleForAll;

  /// No description provided for @matchingCrewAssignResult.
  ///
  /// In pt, this message translates to:
  /// **'Atribuidos: {assigned}. Ignorados (ja no projeto): {dup}. Ignorados (indisponiveis): {unavail}.'**
  String matchingCrewAssignResult(int assigned, int dup, int unavail);

  /// No description provided for @matchingCrewEmptyHint.
  ///
  /// In pt, this message translates to:
  /// **'Crie equipes no separador Equipes.'**
  String get matchingCrewEmptyHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'nl', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'nl':
      return AppLocalizationsNl();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
