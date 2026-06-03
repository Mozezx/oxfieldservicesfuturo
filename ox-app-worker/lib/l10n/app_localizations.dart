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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('pt'),
    Locale('en'),
    Locale('nl'),
    Locale('es')
  ];

  /// No description provided for @agentTitle.
  ///
  /// In pt, this message translates to:
  /// **'Assistente OX'**
  String get agentTitle;

  /// No description provided for @agentSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Assistente de campo'**
  String get agentSubtitle;

  /// No description provided for @agentNewChat.
  ///
  /// In pt, this message translates to:
  /// **'Nova conversa'**
  String get agentNewChat;

  /// No description provided for @agentHistory.
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get agentHistory;

  /// No description provided for @agentClose.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get agentClose;

  /// No description provided for @agentEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Olá! Em que posso ajudar?'**
  String get agentEmptyTitle;

  /// No description provided for @agentEmptyHint.
  ///
  /// In pt, this message translates to:
  /// **'Pergunta sobre os teus trabalhos, horários ou pagamentos.'**
  String get agentEmptyHint;

  /// No description provided for @agentSuggestion1.
  ///
  /// In pt, this message translates to:
  /// **'Que trabalhos tenho atribuídos?'**
  String get agentSuggestion1;

  /// No description provided for @agentSuggestion2.
  ///
  /// In pt, this message translates to:
  /// **'Qual é o meu horário de hoje?'**
  String get agentSuggestion2;

  /// No description provided for @agentSuggestion3.
  ///
  /// In pt, this message translates to:
  /// **'Quanto recebi este mês?'**
  String get agentSuggestion3;

  /// No description provided for @agentUsingTool.
  ///
  /// In pt, this message translates to:
  /// **'A consultar {tool}…'**
  String agentUsingTool(String tool);

  /// No description provided for @agentThinking.
  ///
  /// In pt, this message translates to:
  /// **'A pensar…'**
  String get agentThinking;

  /// No description provided for @agentLoadingThreads.
  ///
  /// In pt, this message translates to:
  /// **'A carregar conversas…'**
  String get agentLoadingThreads;

  /// No description provided for @agentNoThreads.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tens conversas.'**
  String get agentNoThreads;

  /// No description provided for @agentConfirmLabel.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar ação'**
  String get agentConfirmLabel;

  /// No description provided for @agentConfirmGeneric.
  ///
  /// In pt, this message translates to:
  /// **'Confirmas esta ação?'**
  String get agentConfirmGeneric;

  /// No description provided for @agentConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar'**
  String get agentConfirm;

  /// No description provided for @agentCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get agentCancel;

  /// No description provided for @agentPlaceholder.
  ///
  /// In pt, this message translates to:
  /// **'Escreve uma mensagem…'**
  String get agentPlaceholder;

  /// No description provided for @agentPlaceholderPending.
  ///
  /// In pt, this message translates to:
  /// **'Confirma a ação acima…'**
  String get agentPlaceholderPending;

  /// No description provided for @agentMicRecording.
  ///
  /// In pt, this message translates to:
  /// **'A gravar… toca para parar'**
  String get agentMicRecording;

  /// No description provided for @agentFeedbackTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Enviar feedback (desenhar no ecrã)'**
  String get agentFeedbackTooltip;

  /// No description provided for @agentAttach.
  ///
  /// In pt, this message translates to:
  /// **'Anexar imagem'**
  String get agentAttach;

  /// No description provided for @agentMicStart.
  ///
  /// In pt, this message translates to:
  /// **'Gravar voz'**
  String get agentMicStart;

  /// No description provided for @agentMicStop.
  ///
  /// In pt, this message translates to:
  /// **'Parar gravação'**
  String get agentMicStop;

  /// No description provided for @agentAttachError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao enviar a imagem.'**
  String get agentAttachError;

  /// No description provided for @agentMicError.
  ///
  /// In pt, this message translates to:
  /// **'Falha na transcrição.'**
  String get agentMicError;

  /// No description provided for @agentMicDenied.
  ///
  /// In pt, this message translates to:
  /// **'Permite o microfone para usar a voz.'**
  String get agentMicDenied;

  /// No description provided for @feedbackDrawHint.
  ///
  /// In pt, this message translates to:
  /// **'Desenha sobre o ecrã para apontar'**
  String get feedbackDrawHint;

  /// No description provided for @feedbackUndo.
  ///
  /// In pt, this message translates to:
  /// **'Anular'**
  String get feedbackUndo;

  /// No description provided for @feedbackClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get feedbackClear;

  /// No description provided for @feedbackCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get feedbackCancel;

  /// No description provided for @feedbackDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get feedbackDone;

  /// No description provided for @feedbackComposerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Enviar feedback'**
  String get feedbackComposerTitle;

  /// No description provided for @feedbackNoShot.
  ///
  /// In pt, this message translates to:
  /// **'Sem captura de ecrã — escreve a tua nota.'**
  String get feedbackNoShot;

  /// No description provided for @feedbackNoteLabel.
  ///
  /// In pt, this message translates to:
  /// **'A tua nota'**
  String get feedbackNoteLabel;

  /// No description provided for @feedbackNotePlaceholder.
  ///
  /// In pt, this message translates to:
  /// **'O que achas? O que está mal ou pode melhorar?'**
  String get feedbackNotePlaceholder;

  /// No description provided for @feedbackThemeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Tema (opcional)'**
  String get feedbackThemeLabel;

  /// No description provided for @feedbackThemePlaceholder.
  ///
  /// In pt, this message translates to:
  /// **'Sugerido por IA se deixares vazio'**
  String get feedbackThemePlaceholder;

  /// No description provided for @feedbackSubmitError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível enviar. Tenta de novo.'**
  String get feedbackSubmitError;

  /// No description provided for @feedbackSubmit.
  ///
  /// In pt, this message translates to:
  /// **'Enviar feedback'**
  String get feedbackSubmit;

  /// No description provided for @feedbackSavedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Feedback enviado!'**
  String get feedbackSavedTitle;

  /// No description provided for @feedbackSavedHint.
  ///
  /// In pt, this message translates to:
  /// **'Obrigado — a equipa vai analisar.'**
  String get feedbackSavedHint;

  /// No description provided for @feedbackClose.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get feedbackClose;

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'OX Trabalhador'**
  String get appTitle;

  /// No description provided for @emailLabel.
  ///
  /// In pt, this message translates to:
  /// **'E-mail'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get passwordLabel;

  /// No description provided for @errorFieldRequired.
  ///
  /// In pt, this message translates to:
  /// **'Campo obrigatório'**
  String get errorFieldRequired;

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

  /// No description provided for @errorInvalidEmail.
  ///
  /// In pt, this message translates to:
  /// **'E-mail inválido'**
  String get errorInvalidEmail;

  /// No description provided for @errorPasswordShort.
  ///
  /// In pt, this message translates to:
  /// **'Mínimo 6 caracteres'**
  String get errorPasswordShort;

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In pt, this message translates to:
  /// **'Senhas não coincidem'**
  String get errorPasswordMismatch;

  /// No description provided for @commonErrorWithMessage.
  ///
  /// In pt, this message translates to:
  /// **'Erro: {message}'**
  String commonErrorWithMessage(String message);

  /// No description provided for @commonCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar'**
  String get commonConfirm;

  /// No description provided for @loginSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Entre na sua conta de trabalhador'**
  String get loginSubtitle;

  /// No description provided for @loginButton.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get loginButton;

  /// No description provided for @loginForgotPassword.
  ///
  /// In pt, this message translates to:
  /// **'Esqueceu a senha?'**
  String get loginForgotPassword;

  /// No description provided for @loginOrContinueWith.
  ///
  /// In pt, this message translates to:
  /// **'ou continue com'**
  String get loginOrContinueWith;

  /// No description provided for @loginNoAccount.
  ///
  /// In pt, this message translates to:
  /// **'Não tem conta? '**
  String get loginNoAccount;

  /// No description provided for @loginRegisterLink.
  ///
  /// In pt, this message translates to:
  /// **'Cadastre-se'**
  String get loginRegisterLink;

  /// No description provided for @registerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta de trabalhador'**
  String get registerTitle;

  /// No description provided for @registerNameLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nome completo'**
  String get registerNameLabel;

  /// No description provided for @registerConfirmPasswordLabel.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar senha'**
  String get registerConfirmPasswordLabel;

  /// No description provided for @registerButton.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get registerButton;

  /// No description provided for @registerHasAccount.
  ///
  /// In pt, this message translates to:
  /// **'Já tenho conta'**
  String get registerHasAccount;

  /// No description provided for @registerWorkerBadge.
  ///
  /// In pt, this message translates to:
  /// **'Conta de trabalhador'**
  String get registerWorkerBadge;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In pt, this message translates to:
  /// **'Esqueceu a senha?'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Digite seu e-mail e enviaremos um link para redefinir sua senha.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @forgotPasswordSendButton.
  ///
  /// In pt, this message translates to:
  /// **'Enviar link de redefinição'**
  String get forgotPasswordSendButton;

  /// No description provided for @forgotPasswordSuccessTitle.
  ///
  /// In pt, this message translates to:
  /// **'E-mail enviado!'**
  String get forgotPasswordSuccessTitle;

  /// No description provided for @forgotPasswordSuccessBody.
  ///
  /// In pt, this message translates to:
  /// **'Verifique sua caixa de entrada em {email} e clique no link para redefinir sua senha.'**
  String forgotPasswordSuccessBody(String email);

  /// No description provided for @forgotPasswordBackToLogin.
  ///
  /// In pt, this message translates to:
  /// **'Voltar ao login'**
  String get forgotPasswordBackToLogin;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nova senha'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Digite e confirme sua nova senha.'**
  String get resetPasswordSubtitle;

  /// No description provided for @resetPasswordNewLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nova senha'**
  String get resetPasswordNewLabel;

  /// No description provided for @resetPasswordConfirmLabel.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar nova senha'**
  String get resetPasswordConfirmLabel;

  /// No description provided for @resetPasswordButton.
  ///
  /// In pt, this message translates to:
  /// **'Redefinir senha'**
  String get resetPasswordButton;

  /// No description provided for @resetPasswordSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Senha redefinida com sucesso!'**
  String get resetPasswordSuccess;

  /// No description provided for @onboardingSkip.
  ///
  /// In pt, this message translates to:
  /// **'Pular'**
  String get onboardingSkip;

  /// No description provided for @onboardingContinue.
  ///
  /// In pt, this message translates to:
  /// **'Continuar'**
  String get onboardingContinue;

  /// No description provided for @onboardingStart.
  ///
  /// In pt, this message translates to:
  /// **'Começar'**
  String get onboardingStart;

  /// No description provided for @onboardingPage1Title.
  ///
  /// In pt, this message translates to:
  /// **'Oportunidades para você'**
  String get onboardingPage1Title;

  /// No description provided for @onboardingPage1Subtitle.
  ///
  /// In pt, this message translates to:
  /// **'Veja projetos e convites compatíveis com suas habilidades e disponibilidade.'**
  String get onboardingPage1Subtitle;

  /// No description provided for @onboardingPage2Title.
  ///
  /// In pt, this message translates to:
  /// **'Execute com clareza'**
  String get onboardingPage2Title;

  /// No description provided for @onboardingPage2Subtitle.
  ///
  /// In pt, this message translates to:
  /// **'Acompanhe fases, envie evidências e mantenha o cliente informado.'**
  String get onboardingPage2Subtitle;

  /// No description provided for @onboardingPage3Title.
  ///
  /// In pt, this message translates to:
  /// **'Receba com segurança'**
  String get onboardingPage3Title;

  /// No description provided for @onboardingPage3Subtitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamentos via Stripe Connect após a aprovação de cada fase pelo cliente.'**
  String get onboardingPage3Subtitle;

  /// No description provided for @navJobs.
  ///
  /// In pt, this message translates to:
  /// **'Jobs'**
  String get navJobs;

  /// No description provided for @navExecution.
  ///
  /// In pt, this message translates to:
  /// **'Em Execução'**
  String get navExecution;

  /// No description provided for @navNotifications.
  ///
  /// In pt, this message translates to:
  /// **'Notificações'**
  String get navNotifications;

  /// No description provided for @navPayments.
  ///
  /// In pt, this message translates to:
  /// **'Pagamentos'**
  String get navPayments;

  /// No description provided for @navTools.
  ///
  /// In pt, this message translates to:
  /// **'Ferram.'**
  String get navTools;

  /// No description provided for @navProfile.
  ///
  /// In pt, this message translates to:
  /// **'Perfil'**
  String get navProfile;

  /// No description provided for @toolsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas'**
  String get toolsTitle;

  /// No description provided for @toolsTabAll.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get toolsTabAll;

  /// No description provided for @toolsAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Disponível'**
  String get toolsAvailable;

  /// No description provided for @toolsInUse.
  ///
  /// In pt, this message translates to:
  /// **'Em uso'**
  String get toolsInUse;

  /// No description provided for @toolsInUseBy.
  ///
  /// In pt, this message translates to:
  /// **'Em uso por {name}'**
  String toolsInUseBy(String name);

  /// No description provided for @toolsYouHave.
  ///
  /// In pt, this message translates to:
  /// **'Consigo'**
  String get toolsYouHave;

  /// No description provided for @toolsLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar ferramentas'**
  String get toolsLoadError;

  /// No description provided for @toolsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma ferramenta nesta categoria'**
  String get toolsEmpty;

  /// No description provided for @toolsEmptySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'As ferramentas aparecem aqui quando disponíveis para retirada'**
  String get toolsEmptySubtitle;

  /// No description provided for @toolsRequest.
  ///
  /// In pt, this message translates to:
  /// **'Solicitar'**
  String get toolsRequest;

  /// No description provided for @toolsReturn.
  ///
  /// In pt, this message translates to:
  /// **'Devolver'**
  String get toolsReturn;

  /// No description provided for @toolsUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Indisponível'**
  String get toolsUnavailable;

  /// No description provided for @toolsCategory.
  ///
  /// In pt, this message translates to:
  /// **'Categoria'**
  String get toolsCategory;

  /// No description provided for @toolsDetailTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ferramenta'**
  String get toolsDetailTitle;

  /// No description provided for @toolsSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar ferramentas'**
  String get toolsSearchHint;

  /// No description provided for @toolsBadgeAwaitingAdmin.
  ///
  /// In pt, this message translates to:
  /// **'À espera do admin'**
  String get toolsBadgeAwaitingAdmin;

  /// No description provided for @toolsPendingHandoff.
  ///
  /// In pt, this message translates to:
  /// **'Devolução pendente · {name}'**
  String toolsPendingHandoff(String name);

  /// No description provided for @toolsRequestReturn.
  ///
  /// In pt, this message translates to:
  /// **'Pedir devolução'**
  String get toolsRequestReturn;

  /// No description provided for @toolsAdminConfirmsReturnBody.
  ///
  /// In pt, this message translates to:
  /// **'Um administrador confirma quando a ferramenta estiver de volta no armazém.'**
  String get toolsAdminConfirmsReturnBody;

  /// No description provided for @toolsReturnAlreadyPendingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pedido já enviado'**
  String get toolsReturnAlreadyPendingTitle;

  /// No description provided for @toolsReturnAlreadyPendingBody.
  ///
  /// In pt, this message translates to:
  /// **'Aguarde a confirmação de um administrador.'**
  String get toolsReturnAlreadyPendingBody;

  /// No description provided for @toolsReturnRequestRecorded.
  ///
  /// In pt, this message translates to:
  /// **'Pedido de devolução registado'**
  String get toolsReturnRequestRecorded;

  /// No description provided for @toolsEmptySearch.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma ferramenta corresponde à pesquisa'**
  String get toolsEmptySearch;

  /// No description provided for @pushChannelName.
  ///
  /// In pt, this message translates to:
  /// **'OX Notificações'**
  String get pushChannelName;

  /// No description provided for @pushChannelDescription.
  ///
  /// In pt, this message translates to:
  /// **'Notificações do OX Field Services'**
  String get pushChannelDescription;

  /// No description provided for @workerStatusAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Disponível'**
  String get workerStatusAvailable;

  /// No description provided for @workerStatusUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Indisponível'**
  String get workerStatusUnavailable;

  /// No description provided for @workerRating.
  ///
  /// In pt, this message translates to:
  /// **'Avaliação: {rating}'**
  String workerRating(String rating);

  /// No description provided for @defaultWorkerName.
  ///
  /// In pt, this message translates to:
  /// **'Trabalhador'**
  String get defaultWorkerName;

  /// No description provided for @jobsActiveSection.
  ///
  /// In pt, this message translates to:
  /// **'MEUS JOBS ATIVOS'**
  String get jobsActiveSection;

  /// No description provided for @jobsAvailableSection.
  ///
  /// In pt, this message translates to:
  /// **'JOBS DISPONÍVEIS PARA VOCÊ'**
  String get jobsAvailableSection;

  /// No description provided for @jobsNoActive.
  ///
  /// In pt, this message translates to:
  /// **'Seus trabalhos aparecerão aqui'**
  String get jobsNoActive;

  /// No description provided for @jobsNoActiveSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando tiver obras atribuídas, elas aparecerão nesta lista.'**
  String get jobsNoActiveSubtitle;

  /// No description provided for @jobsNoAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Seu trabalho vai aparecer aqui'**
  String get jobsNoAvailable;

  /// No description provided for @jobsNoAvailableSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Novos trabalhos compatíveis com o seu perfil aparecerão aqui quando estiverem disponíveis.'**
  String get jobsNoAvailableSubtitle;

  /// No description provided for @jobsLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar jobs'**
  String get jobsLoadError;

  /// No description provided for @jobCompatibility.
  ///
  /// In pt, this message translates to:
  /// **'Compatibilidade: '**
  String get jobCompatibility;

  /// No description provided for @jobContinueExecution.
  ///
  /// In pt, this message translates to:
  /// **'Continuar execução'**
  String get jobContinueExecution;

  /// No description provided for @jobViewDetails.
  ///
  /// In pt, this message translates to:
  /// **'Ver detalhes'**
  String get jobViewDetails;

  /// No description provided for @phaseOrderLabel.
  ///
  /// In pt, this message translates to:
  /// **'Fase {order}'**
  String phaseOrderLabel(int order);

  /// No description provided for @phaseOrderAndName.
  ///
  /// In pt, this message translates to:
  /// **'Fase {order} — {name}'**
  String phaseOrderAndName(int order, String name);

  /// No description provided for @jobDetailTitle.
  ///
  /// In pt, this message translates to:
  /// **'Detalhes do Job'**
  String get jobDetailTitle;

  /// No description provided for @jobInfoSection.
  ///
  /// In pt, this message translates to:
  /// **'INFORMAÇÕES'**
  String get jobInfoSection;

  /// No description provided for @jobPhasesPaymentsSection.
  ///
  /// In pt, this message translates to:
  /// **'FASES E PAGAMENTOS'**
  String get jobPhasesPaymentsSection;

  /// No description provided for @jobInfoDeadline.
  ///
  /// In pt, this message translates to:
  /// **'Prazo'**
  String get jobInfoDeadline;

  /// No description provided for @jobInfoLocation.
  ///
  /// In pt, this message translates to:
  /// **'Local'**
  String get jobInfoLocation;

  /// No description provided for @jobInfoDescription.
  ///
  /// In pt, this message translates to:
  /// **'Descrição'**
  String get jobInfoDescription;

  /// No description provided for @jobTotal.
  ///
  /// In pt, this message translates to:
  /// **'Total'**
  String get jobTotal;

  /// No description provided for @jobTimelineSection.
  ///
  /// In pt, this message translates to:
  /// **'ATIVIDADE'**
  String get jobTimelineSection;

  /// No description provided for @jobTimelineLoadMore.
  ///
  /// In pt, this message translates to:
  /// **'Carregar mais'**
  String get jobTimelineLoadMore;

  /// No description provided for @jobTimelineEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem atividade.'**
  String get jobTimelineEmpty;

  /// No description provided for @jobTimelineFilter.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar'**
  String get jobTimelineFilter;

  /// No description provided for @jobTimelineFilterTitle.
  ///
  /// In pt, this message translates to:
  /// **'Tipos de evento'**
  String get jobTimelineFilterTitle;

  /// No description provided for @jobTimelineFilterHint.
  ///
  /// In pt, this message translates to:
  /// **'Deixe todos desmarcados para ver todos os tipos.'**
  String get jobTimelineFilterHint;

  /// No description provided for @jobTimelineApply.
  ///
  /// In pt, this message translates to:
  /// **'Aplicar'**
  String get jobTimelineApply;

  /// No description provided for @jobTimelinePaymentAmount.
  ///
  /// In pt, this message translates to:
  /// **'€ {amount}'**
  String jobTimelinePaymentAmount(String amount);

  /// No description provided for @jobTimelineTypeEvidenceUploaded.
  ///
  /// In pt, this message translates to:
  /// **'Evidência enviada'**
  String get jobTimelineTypeEvidenceUploaded;

  /// No description provided for @jobTimelineTypeWorkerComment.
  ///
  /// In pt, this message translates to:
  /// **'Comentário'**
  String get jobTimelineTypeWorkerComment;

  /// No description provided for @jobTimelineTypePhaseStarted.
  ///
  /// In pt, this message translates to:
  /// **'Fase iniciada'**
  String get jobTimelineTypePhaseStarted;

  /// No description provided for @jobTimelineTypePhaseValidated.
  ///
  /// In pt, this message translates to:
  /// **'Fase validada'**
  String get jobTimelineTypePhaseValidated;

  /// No description provided for @jobTimelineTypePhaseRejected.
  ///
  /// In pt, this message translates to:
  /// **'Fase rejeitada'**
  String get jobTimelineTypePhaseRejected;

  /// No description provided for @jobTimelineTypePaymentReleased.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento libertado'**
  String get jobTimelineTypePaymentReleased;

  /// No description provided for @jobAcceptedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Job aceito com sucesso!'**
  String get jobAcceptedSuccess;

  /// No description provided for @jobsNoContractError.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum contrato encontrado para este projeto. Aguarde a atribuição do admin.'**
  String get jobsNoContractError;

  /// No description provided for @jobAcceptButton.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar Job'**
  String get jobAcceptButton;

  /// No description provided for @jobDeclineButton.
  ///
  /// In pt, this message translates to:
  /// **'Recusar'**
  String get jobDeclineButton;

  /// No description provided for @jobAwaitingPaymentMsg.
  ///
  /// In pt, this message translates to:
  /// **'Contrato assinado. Aguardando o cliente efetuar o pagamento para iniciar a execução.'**
  String get jobAwaitingPaymentMsg;

  /// No description provided for @jobAwaitingStartMsg.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento confirmado! O projeto será ativado em breve e as fases aparecerão na aba \"Em Execução\".'**
  String get jobAwaitingStartMsg;

  /// No description provided for @jobAcceptDialogTitle.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar Job'**
  String get jobAcceptDialogTitle;

  /// No description provided for @jobAcceptDialogContent.
  ///
  /// In pt, this message translates to:
  /// **'Ao aceitar, você se compromete a executar todas as fases conforme acordado. Deseja continuar?'**
  String get jobAcceptDialogContent;

  /// No description provided for @dialogAccept.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar'**
  String get dialogAccept;

  /// No description provided for @statusInExecution.
  ///
  /// In pt, this message translates to:
  /// **'Em execução'**
  String get statusInExecution;

  /// No description provided for @statusActiveEscrow.
  ///
  /// In pt, this message translates to:
  /// **'Escrow ativo'**
  String get statusActiveEscrow;

  /// No description provided for @statusContractSigned.
  ///
  /// In pt, this message translates to:
  /// **'Contrato assinado'**
  String get statusContractSigned;

  /// No description provided for @executionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Em Execução'**
  String get executionTitle;

  /// No description provided for @executionYourPhases.
  ///
  /// In pt, this message translates to:
  /// **'SUAS FASES ({count})'**
  String executionYourPhases(int count);

  /// No description provided for @executionFullProjectPhases.
  ///
  /// In pt, this message translates to:
  /// **'Projeto completo: {count} fases'**
  String executionFullProjectPhases(int count);

  /// No description provided for @executionViewAllPhases.
  ///
  /// In pt, this message translates to:
  /// **'Ver todas as fases'**
  String get executionViewAllPhases;

  /// No description provided for @jobRoleLeadWorker.
  ///
  /// In pt, this message translates to:
  /// **'Lead worker'**
  String get jobRoleLeadWorker;

  /// No description provided for @jobRoleFieldWorker.
  ///
  /// In pt, this message translates to:
  /// **'Field worker'**
  String get jobRoleFieldWorker;

  /// No description provided for @jobRoleSupervisor.
  ///
  /// In pt, this message translates to:
  /// **'Supervisor'**
  String get jobRoleSupervisor;

  /// No description provided for @jobMyRoleSection.
  ///
  /// In pt, this message translates to:
  /// **'SUA FUNÇÃO'**
  String get jobMyRoleSection;

  /// No description provided for @jobTeamSizeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Equipe: {count} workers neste projeto'**
  String jobTeamSizeLabel(int count);

  /// No description provided for @jobsEmptyAssignedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto atribuído a você no momento.'**
  String get jobsEmptyAssignedTitle;

  /// No description provided for @jobsEmptyAssignedSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Entre em contato com o admin para ser atribuído a um projeto.'**
  String get jobsEmptyAssignedSubtitle;

  /// No description provided for @executionNoPhases.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum trabalho ainda'**
  String get executionNoPhases;

  /// No description provided for @executionNoPhasesSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando houver fases em execução, elas aparecerão aqui.'**
  String get executionNoPhasesSubtitle;

  /// No description provided for @executionLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar fases: {error}'**
  String executionLoadError(String error);

  /// No description provided for @phaseExecutionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Execução da Fase'**
  String get phaseExecutionTitle;

  /// No description provided for @phaseChecklist.
  ///
  /// In pt, this message translates to:
  /// **'CHECKLIST DA FASE'**
  String get phaseChecklist;

  /// No description provided for @phaseChecklistItemMaterials.
  ///
  /// In pt, this message translates to:
  /// **'Materiais separados'**
  String get phaseChecklistItemMaterials;

  /// No description provided for @phaseChecklistItemPpe.
  ///
  /// In pt, this message translates to:
  /// **'EPIs utilizados'**
  String get phaseChecklistItemPpe;

  /// No description provided for @phaseChecklistItemWorkStarted.
  ///
  /// In pt, this message translates to:
  /// **'Trabalho iniciado'**
  String get phaseChecklistItemWorkStarted;

  /// No description provided for @phaseChecklistItemSafety.
  ///
  /// In pt, this message translates to:
  /// **'Verificação de segurança'**
  String get phaseChecklistItemSafety;

  /// No description provided for @phaseChecklistItemPhotoDoc.
  ///
  /// In pt, this message translates to:
  /// **'Documentação fotográfica'**
  String get phaseChecklistItemPhotoDoc;

  /// No description provided for @phaseEvidences.
  ///
  /// In pt, this message translates to:
  /// **'EVIDÊNCIAS'**
  String get phaseEvidences;

  /// No description provided for @phaseEvidenceCount.
  ///
  /// In pt, this message translates to:
  /// **'{images} foto(s) • {videos} vídeo(s)'**
  String phaseEvidenceCount(int images, int videos);

  /// No description provided for @phaseAmountLabel.
  ///
  /// In pt, this message translates to:
  /// **'€ {amount} nesta fase'**
  String phaseAmountLabel(String amount);

  /// No description provided for @phaseReadyMsg.
  ///
  /// In pt, this message translates to:
  /// **'Pronto para começar? Inicie a fase para liberar o upload de evidências.'**
  String get phaseReadyMsg;

  /// No description provided for @phaseStartButton.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar Fase'**
  String get phaseStartButton;

  /// No description provided for @phaseErrorNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Fase não encontrada.'**
  String get phaseErrorNotFound;

  /// No description provided for @phaseErrorNeedEvidenceBeforeSubmit.
  ///
  /// In pt, this message translates to:
  /// **'Faça upload de pelo menos uma evidência antes de enviar para revisão.'**
  String get phaseErrorNeedEvidenceBeforeSubmit;

  /// No description provided for @phaseAddMedia.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar foto / vídeo'**
  String get phaseAddMedia;

  /// No description provided for @phaseSubmitButton.
  ///
  /// In pt, this message translates to:
  /// **'Marcar fase como concluída'**
  String get phaseSubmitButton;

  /// No description provided for @phaseAddMinPhotos.
  ///
  /// In pt, this message translates to:
  /// **'Adicione pelo menos 3 fotos/vídeos para poder enviar'**
  String get phaseAddMinPhotos;

  /// No description provided for @phaseAddRequiredMedia.
  ///
  /// In pt, this message translates to:
  /// **'É obrigatório enviar 1 foto e 1 vídeo (30s a 1m30s).'**
  String get phaseAddRequiredMedia;

  /// No description provided for @phaseUploadQueueing.
  ///
  /// In pt, this message translates to:
  /// **'Preparando envio offline'**
  String get phaseUploadQueueing;

  /// No description provided for @phaseUploadPhoto.
  ///
  /// In pt, this message translates to:
  /// **'Enviando foto'**
  String get phaseUploadPhoto;

  /// No description provided for @phaseUploadVideo.
  ///
  /// In pt, this message translates to:
  /// **'Enviando vídeo'**
  String get phaseUploadVideo;

  /// No description provided for @phaseUploadFinishing.
  ///
  /// In pt, this message translates to:
  /// **'Finalizando envio'**
  String get phaseUploadFinishing;

  /// No description provided for @phaseOutboxSyncing.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando evidências...'**
  String get phaseOutboxSyncing;

  /// No description provided for @phaseOutboxFailed.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao sincronizar evidências. Tente novamente.'**
  String get phaseOutboxFailed;

  /// No description provided for @phaseOutboxPending.
  ///
  /// In pt, this message translates to:
  /// **'Evidências salvas offline e pendentes de envio.'**
  String get phaseOutboxPending;

  /// No description provided for @phaseOutboxSendNow.
  ///
  /// In pt, this message translates to:
  /// **'Enviar agora'**
  String get phaseOutboxSendNow;

  /// No description provided for @phaseReworkRequested.
  ///
  /// In pt, this message translates to:
  /// **'Retrabalho solicitado'**
  String get phaseReworkRequested;

  /// No description provided for @phaseReworkHint.
  ///
  /// In pt, this message translates to:
  /// **'Adicione novas evidências e reenvie para revisão.'**
  String get phaseReworkHint;

  /// No description provided for @phaseAiChecklistTitle.
  ///
  /// In pt, this message translates to:
  /// **'CHECKLIST IA DA FASE'**
  String get phaseAiChecklistTitle;

  /// No description provided for @phaseAiChecklistRequiresPhoto.
  ///
  /// In pt, this message translates to:
  /// **'recomenda foto'**
  String get phaseAiChecklistRequiresPhoto;

  /// No description provided for @phaseAiWalkthroughButton.
  ///
  /// In pt, this message translates to:
  /// **'Walkthrough IA da fase'**
  String get phaseAiWalkthroughButton;

  /// No description provided for @phaseAiWalkthroughProcessing.
  ///
  /// In pt, this message translates to:
  /// **'Processando com IA... isso pode levar alguns segundos'**
  String get phaseAiWalkthroughProcessing;

  /// No description provided for @phaseAiWalkthroughError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível processar o walkthrough com IA. Continue a fase normalmente.'**
  String get phaseAiWalkthroughError;

  /// No description provided for @phaseAiWalkthroughEmpty.
  ///
  /// In pt, this message translates to:
  /// **'A IA não retornou itens desta vez.'**
  String get phaseAiWalkthroughEmpty;

  /// No description provided for @phaseAiWalkthroughSheetTitle.
  ///
  /// In pt, this message translates to:
  /// **'Checklist Gerado pela IA'**
  String get phaseAiWalkthroughSheetTitle;

  /// No description provided for @phaseAiWalkthroughRequiresPhoto.
  ///
  /// In pt, this message translates to:
  /// **'Recomenda registrar com foto'**
  String get phaseAiWalkthroughRequiresPhoto;

  /// No description provided for @phaseAiWalkthroughDiscard.
  ///
  /// In pt, this message translates to:
  /// **'Descartar'**
  String get phaseAiWalkthroughDiscard;

  /// No description provided for @phaseAiWalkthroughSaved.
  ///
  /// In pt, this message translates to:
  /// **'Checklist IA preparado para a fase.'**
  String get phaseAiWalkthroughSaved;

  /// No description provided for @phaseAiWalkthroughSave.
  ///
  /// In pt, this message translates to:
  /// **'Salvar checklist'**
  String get phaseAiWalkthroughSave;

  /// No description provided for @phaseAwaitingReview.
  ///
  /// In pt, this message translates to:
  /// **'Aguardando o cliente revisar e validar a fase.'**
  String get phaseAwaitingReview;

  /// No description provided for @phaseSubmittedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Fase marcada como concluída!'**
  String get phaseSubmittedSuccess;

  /// No description provided for @phaseStartedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Fase iniciada! Você pode subir as evidências.'**
  String get phaseStartedSuccess;

  /// No description provided for @phaseSubmitDialogTitle.
  ///
  /// In pt, this message translates to:
  /// **'Concluir fase'**
  String get phaseSubmitDialogTitle;

  /// No description provided for @phaseSubmitDialogContent.
  ///
  /// In pt, this message translates to:
  /// **'As evidências ficam disponíveis para o cliente visualizar. O pagamento será solicitado pelo gestor do projeto.'**
  String get phaseSubmitDialogContent;

  /// No description provided for @dialogSend.
  ///
  /// In pt, this message translates to:
  /// **'Enviar'**
  String get dialogSend;

  /// No description provided for @phaseNoActiveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase em execução'**
  String get phaseNoActiveTitle;

  /// No description provided for @phaseNoActiveSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Aceite um job disponível para começar a executar suas fases.'**
  String get phaseNoActiveSubtitle;

  /// No description provided for @phaseStatusInProgress.
  ///
  /// In pt, this message translates to:
  /// **'Em execução'**
  String get phaseStatusInProgress;

  /// No description provided for @phaseStatusUnderReview.
  ///
  /// In pt, this message translates to:
  /// **'Em revisão'**
  String get phaseStatusUnderReview;

  /// No description provided for @phaseStatusEvidenceUploaded.
  ///
  /// In pt, this message translates to:
  /// **'Evidências enviadas'**
  String get phaseStatusEvidenceUploaded;

  /// No description provided for @phaseStatusValidated.
  ///
  /// In pt, this message translates to:
  /// **'Concluída'**
  String get phaseStatusValidated;

  /// No description provided for @phaseStatusRejected.
  ///
  /// In pt, this message translates to:
  /// **'Rejeitada'**
  String get phaseStatusRejected;

  /// No description provided for @phaseStatusPending.
  ///
  /// In pt, this message translates to:
  /// **'Pendente'**
  String get phaseStatusPending;

  /// No description provided for @phaseStatusAwaitingStart.
  ///
  /// In pt, this message translates to:
  /// **'Aguardando início'**
  String get phaseStatusAwaitingStart;

  /// No description provided for @uploadTitle.
  ///
  /// In pt, this message translates to:
  /// **'Evidências ({count}/2)'**
  String uploadTitle(int count);

  /// No description provided for @uploadNoPhoto.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma foto selecionada'**
  String get uploadNoPhoto;

  /// No description provided for @uploadMinPhotos.
  ///
  /// In pt, this message translates to:
  /// **'Mínimo 3 fotos para enviar a fase'**
  String get uploadMinPhotos;

  /// No description provided for @uploadNoMediaSelected.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma evidência selecionada'**
  String get uploadNoMediaSelected;

  /// No description provided for @uploadNeedPhotoAndVideo.
  ///
  /// In pt, this message translates to:
  /// **'Obrigatório: 1 foto e 1 vídeo entre 30s e 1m30s'**
  String get uploadNeedPhotoAndVideo;

  /// No description provided for @uploadSelectedPhoto.
  ///
  /// In pt, this message translates to:
  /// **'Foto selecionada'**
  String get uploadSelectedPhoto;

  /// No description provided for @uploadSelectedVideo.
  ///
  /// In pt, this message translates to:
  /// **'Vídeo selecionado'**
  String get uploadSelectedVideo;

  /// No description provided for @uploadSelectedVideoWithDuration.
  ///
  /// In pt, this message translates to:
  /// **'Vídeo selecionado ({duration})'**
  String uploadSelectedVideoWithDuration(String duration);

  /// No description provided for @uploadRecordVideo.
  ///
  /// In pt, this message translates to:
  /// **'Gravar vídeo'**
  String get uploadRecordVideo;

  /// No description provided for @uploadVideoFromGallery.
  ///
  /// In pt, this message translates to:
  /// **'Vídeo da galeria'**
  String get uploadVideoFromGallery;

  /// No description provided for @uploadConfirmRequired.
  ///
  /// In pt, this message translates to:
  /// **'Enviar foto e vídeo'**
  String get uploadConfirmRequired;

  /// No description provided for @uploadVideoDurationInvalid.
  ///
  /// In pt, this message translates to:
  /// **'O vídeo deve ter entre 30s e 1m30s.'**
  String get uploadVideoDurationInvalid;

  /// No description provided for @uploadTakePhoto.
  ///
  /// In pt, this message translates to:
  /// **'Tirar foto'**
  String get uploadTakePhoto;

  /// No description provided for @uploadFromGallery.
  ///
  /// In pt, this message translates to:
  /// **'Da galeria'**
  String get uploadFromGallery;

  /// No description provided for @uploadConfirmButton.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Confirmar (1 arquivo)} other{Confirmar ({count} arquivos)}}'**
  String uploadConfirmButton(int count);

  /// No description provided for @uploadUploading.
  ///
  /// In pt, this message translates to:
  /// **'Enviando...'**
  String get uploadUploading;

  /// No description provided for @uploadSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Evidências enviadas com sucesso!'**
  String get uploadSuccess;

  /// No description provided for @uploadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro no upload: {error}'**
  String uploadError(String error);

  /// No description provided for @evidenceAiCaptionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Legenda IA'**
  String get evidenceAiCaptionTitle;

  /// No description provided for @evidenceAiCaptionLoading.
  ///
  /// In pt, this message translates to:
  /// **'Gerando legenda...'**
  String get evidenceAiCaptionLoading;

  /// No description provided for @evidenceAiCaptionUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Legenda indisponível'**
  String get evidenceAiCaptionUnavailable;

  /// No description provided for @evidenceAiCaptionGenerate.
  ///
  /// In pt, this message translates to:
  /// **'Gerar com IA'**
  String get evidenceAiCaptionGenerate;

  /// No description provided for @evidenceAiCaptionGenerateError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível gerar a legenda IA.'**
  String get evidenceAiCaptionGenerateError;

  /// No description provided for @evidenceAiCaptionEditTitle.
  ///
  /// In pt, this message translates to:
  /// **'Editar legenda'**
  String get evidenceAiCaptionEditTitle;

  /// No description provided for @evidenceAiCaptionEditHint.
  ///
  /// In pt, this message translates to:
  /// **'Descreva rapidamente a evidência'**
  String get evidenceAiCaptionEditHint;

  /// No description provided for @voiceRecorderMicPermissionRequired.
  ///
  /// In pt, this message translates to:
  /// **'Permissão do microfone necessária para gravar.'**
  String get voiceRecorderMicPermissionRequired;

  /// No description provided for @voiceRecorderMicUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Microfone não disponível.'**
  String get voiceRecorderMicUnavailable;

  /// No description provided for @voiceRecorderTitle.
  ///
  /// In pt, this message translates to:
  /// **'Comentário em áudio'**
  String get voiceRecorderTitle;

  /// No description provided for @voiceRecorderHint.
  ///
  /// In pt, this message translates to:
  /// **'Grave uma mensagem curta. Ela será enviada junto ao comentário.'**
  String get voiceRecorderHint;

  /// No description provided for @voiceRecorderStopAndSend.
  ///
  /// In pt, this message translates to:
  /// **'Parar e enviar'**
  String get voiceRecorderStopAndSend;

  /// No description provided for @voiceRecorderStartRecording.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar gravação'**
  String get voiceRecorderStartRecording;

  /// No description provided for @notificationsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Notificações'**
  String get notificationsTitle;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In pt, this message translates to:
  /// **'Ler todas'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma notificação'**
  String get notificationsEmpty;

  /// No description provided for @notificationsLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar'**
  String get notificationsLoadError;

  /// No description provided for @notificationsLoadErrorWithDetail.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar: {error}'**
  String notificationsLoadErrorWithDetail(String error);

  /// No description provided for @paymentsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Meus Pagamentos'**
  String get paymentsTitle;

  /// No description provided for @paymentsTotalReceived.
  ///
  /// In pt, this message translates to:
  /// **'TOTAL RECEBIDO'**
  String get paymentsTotalReceived;

  /// No description provided for @paymentsReleasedLabel.
  ///
  /// In pt, this message translates to:
  /// **'Acordo direto com o contratante (fora da OX)'**
  String get paymentsReleasedLabel;

  /// No description provided for @paymentsLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar pagamentos'**
  String get paymentsLoadError;

  /// No description provided for @paymentsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum pagamento ainda'**
  String get paymentsEmpty;

  /// No description provided for @paymentsEmptySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'O pagamento das obras é combinado diretamente com o contratante.'**
  String get paymentsEmptySubtitle;

  /// No description provided for @paymentsConnectSetupMessage.
  ///
  /// In pt, this message translates to:
  /// **'Configure sua conta para receber pagamentos. O botão abre o mesmo fluxo seguro da Stripe usado no perfil.'**
  String get paymentsConnectSetupMessage;

  /// No description provided for @paymentStatusReleased.
  ///
  /// In pt, this message translates to:
  /// **'Liberado'**
  String get paymentStatusReleased;

  /// No description provided for @paymentStatusReleasedOn.
  ///
  /// In pt, this message translates to:
  /// **'Liberado em {date}'**
  String paymentStatusReleasedOn(String date);

  /// No description provided for @paymentStatusPending.
  ///
  /// In pt, this message translates to:
  /// **'Aguardando liberação'**
  String get paymentStatusPending;

  /// No description provided for @paymentDefaultTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento'**
  String get paymentDefaultTitle;

  /// No description provided for @profileTitle.
  ///
  /// In pt, this message translates to:
  /// **'Meu Perfil'**
  String get profileTitle;

  /// No description provided for @profileLogoutTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sair'**
  String get profileLogoutTitle;

  /// No description provided for @profileLogoutConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Deseja sair da sua conta?'**
  String get profileLogoutConfirm;

  /// No description provided for @profileStatusSection.
  ///
  /// In pt, this message translates to:
  /// **'STATUS'**
  String get profileStatusSection;

  /// No description provided for @profileSkillsSection.
  ///
  /// In pt, this message translates to:
  /// **'HABILIDADES'**
  String get profileSkillsSection;

  /// No description provided for @profileAvailabilityLabel.
  ///
  /// In pt, this message translates to:
  /// **'Disponibilidade'**
  String get profileAvailabilityLabel;

  /// No description provided for @profileShelterLabel.
  ///
  /// In pt, this message translates to:
  /// **'Certificação Shelter'**
  String get profileShelterLabel;

  /// No description provided for @profileCertifiedValue.
  ///
  /// In pt, this message translates to:
  /// **'Certificado'**
  String get profileCertifiedValue;

  /// No description provided for @profileNotCertifiedValue.
  ///
  /// In pt, this message translates to:
  /// **'Não certificado'**
  String get profileNotCertifiedValue;

  /// No description provided for @profileSkillsHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque nas habilidades para selecioná-las'**
  String get profileSkillsHint;

  /// No description provided for @profileMarkUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Marcar como Indisponível'**
  String get profileMarkUnavailable;

  /// No description provided for @profileMarkAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Marcar como Disponível'**
  String get profileMarkAvailable;

  /// No description provided for @profileSignoutError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao sair: {error}'**
  String profileSignoutError(String error);

  /// No description provided for @profilePhotoTitle.
  ///
  /// In pt, this message translates to:
  /// **'Foto de perfil'**
  String get profilePhotoTitle;

  /// No description provided for @profilePhotoChangeHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque para alterar'**
  String get profilePhotoChangeHint;

  /// No description provided for @profilePhotoGallery.
  ///
  /// In pt, this message translates to:
  /// **'Galeria'**
  String get profilePhotoGallery;

  /// No description provided for @profilePhotoCamera.
  ///
  /// In pt, this message translates to:
  /// **'Câmera'**
  String get profilePhotoCamera;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In pt, this message translates to:
  /// **'Remover foto'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoPromptTitle.
  ///
  /// In pt, this message translates to:
  /// **'Adicione uma foto de perfil'**
  String get profilePhotoPromptTitle;

  /// No description provided for @profilePhotoPromptBody.
  ///
  /// In pt, this message translates to:
  /// **'Ajuda a personalizar a sua conta. Pode alterar mais tarde nas definições de perfil.'**
  String get profilePhotoPromptBody;

  /// No description provided for @profilePhotoPromptLater.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get profilePhotoPromptLater;

  /// No description provided for @profilePhotoUploadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível enviar a foto. Tente novamente.'**
  String get profilePhotoUploadError;

  /// No description provided for @profilePhotoSizeError.
  ///
  /// In pt, this message translates to:
  /// **'A imagem é demasiado grande (máx. 5 MB).'**
  String get profilePhotoSizeError;

  /// No description provided for @profilePhotoTypeError.
  ///
  /// In pt, this message translates to:
  /// **'Use JPEG ou PNG.'**
  String get profilePhotoTypeError;

  /// No description provided for @profilePhotoRemoveMessage.
  ///
  /// In pt, this message translates to:
  /// **'A foto será removida da sua conta.'**
  String get profilePhotoRemoveMessage;

  /// No description provided for @bankSection.
  ///
  /// In pt, this message translates to:
  /// **'CONTA DE RECEBIMENTO'**
  String get bankSection;

  /// No description provided for @bankNotStartedDesc.
  ///
  /// In pt, this message translates to:
  /// **'Toque em Configurar para criar a conta Connect e preencher dados bancários no formulário seguro da Stripe.'**
  String get bankNotStartedDesc;

  /// No description provided for @bankConfigureButton.
  ///
  /// In pt, this message translates to:
  /// **'Configurar agora'**
  String get bankConfigureButton;

  /// No description provided for @bankPendingDesc.
  ///
  /// In pt, this message translates to:
  /// **'Sua conta foi criada, mas algumas informações ainda são necessárias para começar a receber:'**
  String get bankPendingDesc;

  /// No description provided for @bankContinueButton.
  ///
  /// In pt, this message translates to:
  /// **'Continuar cadastro'**
  String get bankContinueButton;

  /// No description provided for @bankActivePaymentInfo.
  ///
  /// In pt, this message translates to:
  /// **'Pagamentos são depositados em até 2 dias úteis após cada fase ser validada pelo cliente.'**
  String get bankActivePaymentInfo;

  /// No description provided for @bankUpdateButton.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar dados bancários'**
  String get bankUpdateButton;

  /// No description provided for @bankRestrictedDefault.
  ///
  /// In pt, this message translates to:
  /// **'Há pendências bloqueando os recebimentos.'**
  String get bankRestrictedDefault;

  /// No description provided for @bankResolveButton.
  ///
  /// In pt, this message translates to:
  /// **'Resolver pendências'**
  String get bankResolveButton;

  /// No description provided for @bankStatusActive.
  ///
  /// In pt, this message translates to:
  /// **'Ativo'**
  String get bankStatusActive;

  /// No description provided for @bankStatusPending.
  ///
  /// In pt, this message translates to:
  /// **'Em verificação'**
  String get bankStatusPending;

  /// No description provided for @bankStatusRestricted.
  ///
  /// In pt, this message translates to:
  /// **'Suspenso'**
  String get bankStatusRestricted;

  /// No description provided for @bankStatusNotConfigured.
  ///
  /// In pt, this message translates to:
  /// **'Não configurado'**
  String get bankStatusNotConfigured;

  /// No description provided for @bankAccountDefault.
  ///
  /// In pt, this message translates to:
  /// **'Conta bancária'**
  String get bankAccountDefault;

  /// No description provided for @bankOnboardingError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir o link de onboarding'**
  String get bankOnboardingError;

  /// No description provided for @bankRetryButton.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get bankRetryButton;

  /// No description provided for @bankStatusError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao verificar status: {error}'**
  String bankStatusError(String error);

  /// No description provided for @bankReqFullName.
  ///
  /// In pt, this message translates to:
  /// **'Nome completo'**
  String get bankReqFullName;

  /// No description provided for @bankReqBirthDate.
  ///
  /// In pt, this message translates to:
  /// **'Data de nascimento'**
  String get bankReqBirthDate;

  /// No description provided for @bankReqIdDocument.
  ///
  /// In pt, this message translates to:
  /// **'Documento de identidade'**
  String get bankReqIdDocument;

  /// No description provided for @bankReqAddress.
  ///
  /// In pt, this message translates to:
  /// **'Endereço residencial'**
  String get bankReqAddress;

  /// No description provided for @bankReqBankData.
  ///
  /// In pt, this message translates to:
  /// **'Dados bancários (IBAN ou conta)'**
  String get bankReqBankData;

  /// No description provided for @bankReqStripeTerms.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar termos da Stripe'**
  String get bankReqStripeTerms;

  /// No description provided for @bankReqProfile.
  ///
  /// In pt, this message translates to:
  /// **'Perfil profissional'**
  String get bankReqProfile;

  /// No description provided for @bankStripeDisabledPastDue.
  ///
  /// In pt, this message translates to:
  /// **'Faltam informações ou há dados em atraso na sua conta. Conclua o cadastro na Stripe para voltar a receber.'**
  String get bankStripeDisabledPastDue;

  /// No description provided for @bankStripeDisabledPendingVerification.
  ///
  /// In pt, this message translates to:
  /// **'A Stripe está a verificar os seus dados. Volte mais tarde ou complete o que pedirem no formulário.'**
  String get bankStripeDisabledPendingVerification;

  /// No description provided for @bankStripeDisabledUnderReview.
  ///
  /// In pt, this message translates to:
  /// **'A sua conta está em análise. Aguarde ou atualize os dados se a Stripe pedir.'**
  String get bankStripeDisabledUnderReview;

  /// No description provided for @bankStripeDisabledRejected.
  ///
  /// In pt, this message translates to:
  /// **'A conta de pagamentos não foi aceite pela Stripe. Contacte o suporte OX se precisar de ajuda.'**
  String get bankStripeDisabledRejected;

  /// No description provided for @bankReqProductDescription.
  ///
  /// In pt, this message translates to:
  /// **'Descrição da atividade ou dos serviços'**
  String get bankReqProductDescription;

  /// No description provided for @bankReqBusinessType.
  ///
  /// In pt, this message translates to:
  /// **'Tipo de negócio (individual ou empresa)'**
  String get bankReqBusinessType;

  /// No description provided for @bankReqRepresentativeDetails.
  ///
  /// In pt, this message translates to:
  /// **'Dados do representante legal'**
  String get bankReqRepresentativeDetails;

  /// No description provided for @bankReqRepresentativeAddress.
  ///
  /// In pt, this message translates to:
  /// **'Morada do representante'**
  String get bankReqRepresentativeAddress;

  /// No description provided for @bankReqCompanyInfo.
  ///
  /// In pt, this message translates to:
  /// **'Dados da empresa'**
  String get bankReqCompanyInfo;

  /// No description provided for @bankReqContactEmailPhone.
  ///
  /// In pt, this message translates to:
  /// **'Email ou telefone de contacto'**
  String get bankReqContactEmailPhone;

  /// No description provided for @bankReqWebsiteOrSocial.
  ///
  /// In pt, this message translates to:
  /// **'Site ou presença online do negócio'**
  String get bankReqWebsiteOrSocial;

  /// No description provided for @bankReqAdditionalVerification.
  ///
  /// In pt, this message translates to:
  /// **'Documento ou verificação extra pedida pela Stripe'**
  String get bankReqAdditionalVerification;

  /// No description provided for @bankReqFallbackStripeForm.
  ///
  /// In pt, this message translates to:
  /// **'Informação em falta — complete no formulário seguro da Stripe'**
  String get bankReqFallbackStripeForm;

  /// No description provided for @bankConnectBrowserHint.
  ///
  /// In pt, this message translates to:
  /// **'Abre o fluxo da Stripe no navegador. Ao terminar, volte a este app para atualizar o estado da conta.'**
  String get bankConnectBrowserHint;

  /// No description provided for @stripeConnectBannerMessage.
  ///
  /// In pt, this message translates to:
  /// **'Conta de pagamentos incompleta. Conclua no perfil para receber transferências.'**
  String get stripeConnectBannerMessage;

  /// No description provided for @stripeConnectBannerCta.
  ///
  /// In pt, this message translates to:
  /// **'Ir ao perfil'**
  String get stripeConnectBannerCta;

  /// No description provided for @notifUserWelcomeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Bem-vindo ao OX Field Service'**
  String get notifUserWelcomeTitle;

  /// No description provided for @notifUserWelcomeBody.
  ///
  /// In pt, this message translates to:
  /// **'Sua conta foi criada com sucesso.'**
  String get notifUserWelcomeBody;

  /// No description provided for @notifWorkerInvitedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Convite para projeto'**
  String get notifWorkerInvitedTitle;

  /// No description provided for @notifWorkerInvitedBody.
  ///
  /// In pt, this message translates to:
  /// **'Você foi selecionado para o projeto \"{projectTitle}\".'**
  String notifWorkerInvitedBody(String projectTitle);

  /// No description provided for @notifWorkerAssignedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Atribuição confirmada'**
  String get notifWorkerAssignedTitle;

  /// No description provided for @notifWorkerAssignedBody.
  ///
  /// In pt, this message translates to:
  /// **'Você está atribuído ao projeto \"{projectTitle}\".'**
  String notifWorkerAssignedBody(String projectTitle);

  /// No description provided for @notifContractCreatedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Novo contrato'**
  String get notifContractCreatedTitle;

  /// No description provided for @notifContractCreatedBody.
  ///
  /// In pt, this message translates to:
  /// **'Você foi atribuído ao projeto \"{projectTitle}\". Assine o contrato para continuar.'**
  String notifContractCreatedBody(String projectTitle);

  /// No description provided for @notifContractSignedWorkerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Contrato assinado'**
  String get notifContractSignedWorkerTitle;

  /// No description provided for @notifContractSignedWorkerBody.
  ///
  /// In pt, this message translates to:
  /// **'Você assinou o contrato do projeto \"{projectTitle}\".'**
  String notifContractSignedWorkerBody(String projectTitle);

  /// No description provided for @notifEscrowHeldTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento em escrow'**
  String get notifEscrowHeldTitle;

  /// No description provided for @notifEscrowHeldBody.
  ///
  /// In pt, this message translates to:
  /// **'O valor do projeto \"{projectTitle}\" está retido em escrow.'**
  String notifEscrowHeldBody(String projectTitle);

  /// No description provided for @notifProjectActivatedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto ativo'**
  String get notifProjectActivatedTitle;

  /// No description provided for @notifProjectActivatedBody.
  ///
  /// In pt, this message translates to:
  /// **'O projeto \"{projectTitle}\" está em andamento.'**
  String notifProjectActivatedBody(String projectTitle);

  /// No description provided for @notifPhaseStartedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fase iniciada'**
  String get notifPhaseStartedTitle;

  /// No description provided for @notifPhaseStartedBody.
  ///
  /// In pt, this message translates to:
  /// **'A fase \"{phaseName}\" do projeto \"{projectTitle}\" foi iniciada.'**
  String notifPhaseStartedBody(String phaseName, String projectTitle);

  /// No description provided for @notifPhaseValidatedWorkerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fase aprovada'**
  String get notifPhaseValidatedWorkerTitle;

  /// No description provided for @notifPhaseValidatedWorkerBody.
  ///
  /// In pt, this message translates to:
  /// **'Sua fase \"{phaseName}\" foi aprovada em \"{projectTitle}\".'**
  String notifPhaseValidatedWorkerBody(String phaseName, String projectTitle);

  /// No description provided for @notifPhaseRejectedWorkerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fase rejeitada'**
  String get notifPhaseRejectedWorkerTitle;

  /// No description provided for @notifPhaseRejectedWorkerBody.
  ///
  /// In pt, this message translates to:
  /// **'A fase \"{phaseName}\" de \"{projectTitle}\" foi rejeitada e precisa de ajustes.'**
  String notifPhaseRejectedWorkerBody(String phaseName, String projectTitle);

  /// No description provided for @notifPaymentTransferredWorkerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Transferência recebida'**
  String get notifPaymentTransferredWorkerTitle;

  /// No description provided for @notifPaymentTransferredWorkerBody.
  ///
  /// In pt, this message translates to:
  /// **'Foi creditado € {amount} no projeto \"{projectTitle}\".'**
  String notifPaymentTransferredWorkerBody(String amount, String projectTitle);

  /// No description provided for @notifEscrowReleasedWorkerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento liberado'**
  String get notifEscrowReleasedWorkerTitle;

  /// No description provided for @notifEscrowReleasedWorkerBody.
  ///
  /// In pt, this message translates to:
  /// **'O pagamento do projeto \"{projectTitle}\" foi liberado.'**
  String notifEscrowReleasedWorkerBody(String projectTitle);

  /// No description provided for @notifProjectClosedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto encerrado'**
  String get notifProjectClosedTitle;

  /// No description provided for @notifProjectClosedBody.
  ///
  /// In pt, this message translates to:
  /// **'O projeto \"{projectTitle}\" foi encerrado.'**
  String notifProjectClosedBody(String projectTitle);

  /// No description provided for @notifWorkerRatedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nova avaliação'**
  String get notifWorkerRatedTitle;

  /// No description provided for @notifWorkerRatedBody.
  ///
  /// In pt, this message translates to:
  /// **'Você recebeu nota {score} no projeto \"{projectTitle}\".'**
  String notifWorkerRatedBody(String score, String projectTitle);

  /// No description provided for @notifProjectCreatedClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto criado'**
  String get notifProjectCreatedClientTitle;

  /// No description provided for @notifProjectCreatedClientBody.
  ///
  /// In pt, this message translates to:
  /// **'O projeto \"{projectTitle}\" foi criado.'**
  String notifProjectCreatedClientBody(String projectTitle);

  /// No description provided for @notifProjectCreatedAdminTitle.
  ///
  /// In pt, this message translates to:
  /// **'Novo projeto'**
  String get notifProjectCreatedAdminTitle;

  /// No description provided for @notifProjectCreatedAdminBody.
  ///
  /// In pt, this message translates to:
  /// **'O cliente criou o projeto \"{projectTitle}\".'**
  String notifProjectCreatedAdminBody(String projectTitle);

  /// No description provided for @notifProjectInValidationTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto em validação'**
  String get notifProjectInValidationTitle;

  /// No description provided for @notifProjectInValidationBody.
  ///
  /// In pt, this message translates to:
  /// **'\"{projectTitle}\" foi enviado para validação.'**
  String notifProjectInValidationBody(String projectTitle);

  /// No description provided for @notifProjectMatchedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto em andamento'**
  String get notifProjectMatchedTitle;

  /// No description provided for @notifProjectMatchedBody.
  ///
  /// In pt, this message translates to:
  /// **'{projectTitle} está em andamento e aguarda execução.'**
  String notifProjectMatchedBody(String projectTitle);

  /// No description provided for @notifProjectClosingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto em encerramento'**
  String get notifProjectClosingTitle;

  /// No description provided for @notifProjectClosingBody.
  ///
  /// In pt, this message translates to:
  /// **'Todas as fases de \"{projectTitle}\" foram validadas. Encerramento em curso.'**
  String notifProjectClosingBody(String projectTitle);

  /// No description provided for @notifProjectRejectedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto rejeitado'**
  String get notifProjectRejectedTitle;

  /// No description provided for @notifProjectRejectedBody.
  ///
  /// In pt, this message translates to:
  /// **'O projeto \"{projectTitle}\" foi rejeitado.'**
  String notifProjectRejectedBody(String projectTitle);

  /// No description provided for @notifProjectUpdatedGenericTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projeto atualizado'**
  String get notifProjectUpdatedGenericTitle;

  /// No description provided for @notifProjectUpdatedGenericBody.
  ///
  /// In pt, this message translates to:
  /// **'O status do projeto \"{projectTitle}\" mudou.'**
  String notifProjectUpdatedGenericBody(String projectTitle);

  /// No description provided for @notifPhaseEvidenceUploadedClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Novas atualizações'**
  String get notifPhaseEvidenceUploadedClientTitle;

  /// No description provided for @notifPhaseEvidenceUploadedClientBody.
  ///
  /// In pt, this message translates to:
  /// **'{workerName} enviou atualizações em {phaseName}.'**
  String notifPhaseEvidenceUploadedClientBody(
      String workerName, String phaseName, String projectTitle);

  /// No description provided for @notifPhaseEvidenceUploadedAdminTitle.
  ///
  /// In pt, this message translates to:
  /// **'Novas atualizações'**
  String get notifPhaseEvidenceUploadedAdminTitle;

  /// No description provided for @notifPhaseEvidenceUploadedAdminBody.
  ///
  /// In pt, this message translates to:
  /// **'{workerName} enviou atualizações em {phaseName}.'**
  String notifPhaseEvidenceUploadedAdminBody(
      String workerName, String projectTitle, String phaseName);

  /// No description provided for @notifPhaseUnderReviewClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fase em revisão'**
  String get notifPhaseUnderReviewClientTitle;

  /// No description provided for @notifPhaseUnderReviewClientBody.
  ///
  /// In pt, this message translates to:
  /// **'A fase \"{phaseName}\" de \"{projectTitle}\" está aguardando sua validação.'**
  String notifPhaseUnderReviewClientBody(String phaseName, String projectTitle);

  /// No description provided for @notifPhaseValidatedClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fase validada'**
  String get notifPhaseValidatedClientTitle;

  /// No description provided for @notifPhaseValidatedClientBody.
  ///
  /// In pt, this message translates to:
  /// **'A fase \"{phaseName}\" do projeto \"{projectTitle}\" foi validada.'**
  String notifPhaseValidatedClientBody(String phaseName, String projectTitle);

  /// No description provided for @notifPhaseRejectedClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Rejeição registrada'**
  String get notifPhaseRejectedClientTitle;

  /// No description provided for @notifPhaseRejectedClientBody.
  ///
  /// In pt, this message translates to:
  /// **'A fase \"{phaseName}\" foi marcada como rejeitada no projeto \"{projectTitle}\".'**
  String notifPhaseRejectedClientBody(String phaseName, String projectTitle);

  /// No description provided for @notifContractSignedClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Contrato assinado'**
  String get notifContractSignedClientTitle;

  /// No description provided for @notifContractSignedClientBody.
  ///
  /// In pt, this message translates to:
  /// **'O contrato do projeto \"{projectTitle}\" foi assinado pelo trabalhador.'**
  String notifContractSignedClientBody(String projectTitle);

  /// No description provided for @notifContractSignedAdminTitle.
  ///
  /// In pt, this message translates to:
  /// **'Contrato assinado'**
  String get notifContractSignedAdminTitle;

  /// No description provided for @notifContractSignedAdminBody.
  ///
  /// In pt, this message translates to:
  /// **'Projeto \"{projectTitle}\" — contrato assinado.'**
  String notifContractSignedAdminBody(String projectTitle);

  /// No description provided for @notifEscrowReleasedClientTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento concluído'**
  String get notifEscrowReleasedClientTitle;

  /// No description provided for @notifEscrowReleasedClientBody.
  ///
  /// In pt, this message translates to:
  /// **'O pagamento do projeto \"{projectTitle}\" foi transferido com sucesso.'**
  String notifEscrowReleasedClientBody(String projectTitle);

  /// No description provided for @notifPaymentTransferredAdminTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento transferido'**
  String get notifPaymentTransferredAdminTitle;

  /// No description provided for @notifPaymentTransferredAdminBody.
  ///
  /// In pt, this message translates to:
  /// **'Projeto \"{projectTitle}\" — transferência ao trabalhador registrada.'**
  String notifPaymentTransferredAdminBody(String projectTitle);

  /// No description provided for @notifPaymentFailedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Falha no pagamento'**
  String get notifPaymentFailedTitle;

  /// No description provided for @notifPaymentFailedBody.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir o pagamento do projeto \"{projectTitle}\".'**
  String notifPaymentFailedBody(String projectTitle);

  /// No description provided for @notifPaymentFailedAdminTitle.
  ///
  /// In pt, this message translates to:
  /// **'Falha no pagamento'**
  String get notifPaymentFailedAdminTitle;

  /// No description provided for @notifPaymentFailedAdminBody.
  ///
  /// In pt, this message translates to:
  /// **'Projeto \"{projectTitle}\" — pagamento falhou.'**
  String notifPaymentFailedAdminBody(String projectTitle);

  /// No description provided for @offlineBanner.
  ///
  /// In pt, this message translates to:
  /// **'Modo offline'**
  String get offlineBanner;

  /// No description provided for @pendingActions.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 ação pendente} other{{count} ações pendentes}}'**
  String pendingActions(int count);

  /// No description provided for @failedActions.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 falha} other{{count} falhas}}'**
  String failedActions(int count);

  /// No description provided for @staleDataAt.
  ///
  /// In pt, this message translates to:
  /// **'Cache offline de {time}'**
  String staleDataAt(String time);

  /// No description provided for @outboxTrayTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sincronização'**
  String get outboxTrayTitle;

  /// No description provided for @outboxRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar agora'**
  String get outboxRetry;

  /// No description provided for @outboxDiscard.
  ///
  /// In pt, this message translates to:
  /// **'Descartar'**
  String get outboxDiscard;

  /// No description provided for @outboxFailedPermanent.
  ///
  /// In pt, this message translates to:
  /// **'Falha permanente'**
  String get outboxFailedPermanent;

  /// No description provided for @actionEnqueuedOffline.
  ///
  /// In pt, this message translates to:
  /// **'Ação colocada na fila offline'**
  String get actionEnqueuedOffline;

  /// No description provided for @navProjects.
  ///
  /// In pt, this message translates to:
  /// **'Projetos'**
  String get navProjects;

  /// No description provided for @commonClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get commonClear;

  /// No description provided for @commonSeeAll.
  ///
  /// In pt, this message translates to:
  /// **'Ver tudo'**
  String get commonSeeAll;

  /// No description provided for @loginWelcomeBack.
  ///
  /// In pt, this message translates to:
  /// **'Bem-vindo de volta'**
  String get loginWelcomeBack;

  /// No description provided for @registerSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Crie sua conta de trabalhador'**
  String get registerSubtitle;

  /// No description provided for @languageSelectorTitle.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get languageSelectorTitle;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In pt, this message translates to:
  /// **'Bom dia'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In pt, this message translates to:
  /// **'Boa tarde'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In pt, this message translates to:
  /// **'Boa noite'**
  String get homeGreetingEvening;

  /// No description provided for @homeHeaderSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Veja seus projetos de hoje'**
  String get homeHeaderSubtitle;

  /// No description provided for @homeQuickActionMyProjects.
  ///
  /// In pt, this message translates to:
  /// **'Meus Projetos'**
  String get homeQuickActionMyProjects;

  /// No description provided for @homeQuickActionMap.
  ///
  /// In pt, this message translates to:
  /// **'Mapa'**
  String get homeQuickActionMap;

  /// No description provided for @workerMapTitle.
  ///
  /// In pt, this message translates to:
  /// **'Mapa de projetos'**
  String get workerMapTitle;

  /// No description provided for @workerMapEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto com endereco para mostrar no mapa.'**
  String get workerMapEmpty;

  /// No description provided for @workerMapGeocodeWarning.
  ///
  /// In pt, this message translates to:
  /// **'{count} projeto(s) nao puderam ser colocados no mapa.'**
  String workerMapGeocodeWarning(int count);

  /// No description provided for @workerMapLocationPermissionDenied.
  ///
  /// In pt, this message translates to:
  /// **'E preciso permitir a localizacao para centrar o mapa na sua posicao.'**
  String get workerMapLocationPermissionDenied;

  /// No description provided for @homeRecentActivity.
  ///
  /// In pt, this message translates to:
  /// **'Atividade Recente'**
  String get homeRecentActivity;

  /// No description provided for @homeNoRecentActivity.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma atividade recente'**
  String get homeNoRecentActivity;

  /// No description provided for @homeNoRecentPhotos.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem imagens recentes nos teus projetos.'**
  String get homeNoRecentPhotos;

  /// No description provided for @homeActivityDaysShort.
  ///
  /// In pt, this message translates to:
  /// **'{days}d'**
  String homeActivityDaysShort(int days);

  /// No description provided for @homeMyWork.
  ///
  /// In pt, this message translates to:
  /// **'Meu Trabalho'**
  String get homeMyWork;

  /// No description provided for @homeFilterRecent.
  ///
  /// In pt, this message translates to:
  /// **'Recentes'**
  String get homeFilterRecent;

  /// No description provided for @homeFilterActive.
  ///
  /// In pt, this message translates to:
  /// **'Ativos'**
  String get homeFilterActive;

  /// No description provided for @homeFilterFavorites.
  ///
  /// In pt, this message translates to:
  /// **'Fases'**
  String get homeFilterFavorites;

  /// No description provided for @homeDateFilterAll.
  ///
  /// In pt, this message translates to:
  /// **'Todos os dias'**
  String get homeDateFilterAll;

  /// No description provided for @homeDateFilterToday.
  ///
  /// In pt, this message translates to:
  /// **'Hoje'**
  String get homeDateFilterToday;

  /// No description provided for @homeDateFilterTomorrow.
  ///
  /// In pt, this message translates to:
  /// **'Amanhã'**
  String get homeDateFilterTomorrow;

  /// No description provided for @homeDateFilterPhaseless.
  ///
  /// In pt, this message translates to:
  /// **'Sem Fases'**
  String get homeDateFilterPhaseless;

  /// No description provided for @homeOpenExecution.
  ///
  /// In pt, this message translates to:
  /// **'Abrir execução'**
  String get homeOpenExecution;

  /// No description provided for @homeNoPhaselessProjects.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto sem fases'**
  String get homeNoPhaselessProjects;

  /// No description provided for @homeNoPhaselessProjectsSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Todos os seus projetos têm fases configuradas'**
  String get homeNoPhaselessProjectsSubtitle;

  /// No description provided for @homeNoAssignedProjectTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto atribuido ainda'**
  String get homeNoAssignedProjectTitle;

  /// No description provided for @homeNoAssignedProjectSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando um projeto for atribuido, ele aparecera aqui.'**
  String get homeNoAssignedProjectSubtitle;

  /// No description provided for @homeNoProjectFound.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto encontrado'**
  String get homeNoProjectFound;

  /// No description provided for @homeNoProjectFoundSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Projetos atribuídos a você aparecerão aqui'**
  String get homeNoProjectFoundSubtitle;

  /// No description provided for @homeSeeAll.
  ///
  /// In pt, this message translates to:
  /// **'Ver tudo'**
  String get homeSeeAll;

  /// No description provided for @homeTeamSectionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Minha equipe'**
  String get homeTeamSectionTitle;

  /// No description provided for @homeTeamMembersLabel.
  ///
  /// In pt, this message translates to:
  /// **'Membros'**
  String get homeTeamMembersLabel;

  /// No description provided for @homeTeamProjectsLabel.
  ///
  /// In pt, this message translates to:
  /// **'Projetos'**
  String get homeTeamProjectsLabel;

  /// No description provided for @homeTeamEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Sem equipe ou ainda sem projeto em comum com os colegas.'**
  String get homeTeamEmpty;

  /// No description provided for @homeTeamYou.
  ///
  /// In pt, this message translates to:
  /// **'Você'**
  String get homeTeamYou;

  /// No description provided for @homeTeamNoSharedProjects.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há projetos com atribuição desta equipa.'**
  String get homeTeamNoSharedProjects;

  /// No description provided for @homeProjectPeersTitle.
  ///
  /// In pt, this message translates to:
  /// **'Colegas nos teus projetos'**
  String get homeProjectPeersTitle;

  /// No description provided for @homeCrewGroupsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Grupos (crew)'**
  String get homeCrewGroupsTitle;

  /// No description provided for @projectsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Projetos'**
  String get projectsTitle;

  /// No description provided for @projectsSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar projetos...'**
  String get projectsSearchHint;

  /// No description provided for @projectsFilterAll.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get projectsFilterAll;

  /// No description provided for @projectsFilterActive.
  ///
  /// In pt, this message translates to:
  /// **'Ativos'**
  String get projectsFilterActive;

  /// No description provided for @projectsFilterCompleted.
  ///
  /// In pt, this message translates to:
  /// **'Concluídos'**
  String get projectsFilterCompleted;

  /// No description provided for @projectsUnavailableTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto disponivel agora'**
  String get projectsUnavailableTitle;

  /// No description provided for @projectsUnavailableSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando houver projetos para voce, eles aparecerao aqui.'**
  String get projectsUnavailableSubtitle;

  /// No description provided for @projectsLoadFailedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nao foi possivel carregar projetos'**
  String get projectsLoadFailedTitle;

  /// No description provided for @projectsEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum projeto'**
  String get projectsEmptyTitle;

  /// No description provided for @projectsEmptySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Seus projetos atribuídos aparecem aqui'**
  String get projectsEmptySubtitle;

  /// No description provided for @projectsNoResults.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum resultado para \"{query}\"'**
  String projectsNoResults(String query);

  /// No description provided for @projectsStatusSign.
  ///
  /// In pt, this message translates to:
  /// **'Assinar'**
  String get projectsStatusSign;

  /// No description provided for @projectsStatusActive.
  ///
  /// In pt, this message translates to:
  /// **'Ativo'**
  String get projectsStatusActive;

  /// No description provided for @projectsRoleLead.
  ///
  /// In pt, this message translates to:
  /// **'Líder'**
  String get projectsRoleLead;

  /// No description provided for @projectsRoleField.
  ///
  /// In pt, this message translates to:
  /// **'Campo'**
  String get projectsRoleField;

  /// No description provided for @projectsTeamLabel.
  ///
  /// In pt, this message translates to:
  /// **'Equipe'**
  String get projectsTeamLabel;

  /// No description provided for @projectsPhasesProgress.
  ///
  /// In pt, this message translates to:
  /// **'{done}/{total} fases'**
  String projectsPhasesProgress(int done, int total);

  /// No description provided for @projectStatusAwaiting.
  ///
  /// In pt, this message translates to:
  /// **'Aguardando'**
  String get projectStatusAwaiting;

  /// No description provided for @projectStatusClosing.
  ///
  /// In pt, this message translates to:
  /// **'Encerrando'**
  String get projectStatusClosing;

  /// No description provided for @projectStatusClosed.
  ///
  /// In pt, this message translates to:
  /// **'Encerrado'**
  String get projectStatusClosed;

  /// No description provided for @cameraTitle.
  ///
  /// In pt, this message translates to:
  /// **'Câmera'**
  String get cameraTitle;

  /// No description provided for @cameraChooseModeHint.
  ///
  /// In pt, this message translates to:
  /// **'Escolha o modo abaixo para abrir a câmera'**
  String get cameraChooseModeHint;

  /// No description provided for @cameraVideoMode.
  ///
  /// In pt, this message translates to:
  /// **'Vídeo'**
  String get cameraVideoMode;

  /// No description provided for @cameraCaptureError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao capturar: {error}'**
  String cameraCaptureError(String error);

  /// No description provided for @cameraNoActivePhase.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase ativa encontrada. Abra um projeto primeiro.'**
  String get cameraNoActivePhase;

  /// No description provided for @cameraNoActivePhaseShort.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase ativa'**
  String get cameraNoActivePhaseShort;

  /// No description provided for @cameraAddedToPhase.
  ///
  /// In pt, this message translates to:
  /// **'Adicionado à fase \"{phaseName}\"'**
  String cameraAddedToPhase(String phaseName);

  /// No description provided for @cameraPreviewTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pré-visualização'**
  String get cameraPreviewTitle;

  /// No description provided for @cameraCapturedVideo.
  ///
  /// In pt, this message translates to:
  /// **'Vídeo capturado'**
  String get cameraCapturedVideo;

  /// No description provided for @cameraAiCaptionHint.
  ///
  /// In pt, this message translates to:
  /// **'Legenda IA gerada automaticamente após o envio para revisão.'**
  String get cameraAiCaptionHint;

  /// No description provided for @cameraPhaseLoading.
  ///
  /// In pt, this message translates to:
  /// **'A carregar fase…'**
  String get cameraPhaseLoading;

  /// No description provided for @cameraTargetPhaseLabel.
  ///
  /// In pt, this message translates to:
  /// **'Enviar para a fase'**
  String get cameraTargetPhaseLabel;

  /// No description provided for @phaseStartingAutomatically.
  ///
  /// In pt, this message translates to:
  /// **'A iniciar a fase automaticamente…'**
  String get phaseStartingAutomatically;

  /// No description provided for @cameraActivePhase.
  ///
  /// In pt, this message translates to:
  /// **'Fase ativa: {phaseName}'**
  String cameraActivePhase(String phaseName);

  /// No description provided for @cameraDiscard.
  ///
  /// In pt, this message translates to:
  /// **'Descartar'**
  String get cameraDiscard;

  /// No description provided for @cameraAddToPhase.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar à Fase'**
  String get cameraAddToPhase;

  /// No description provided for @evidenceCommentsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Evidencia'**
  String get evidenceCommentsTitle;

  /// No description provided for @evidenceCommentsSaveError.
  ///
  /// In pt, this message translates to:
  /// **'Nao foi possivel salvar o comentario.'**
  String get evidenceCommentsSaveError;

  /// No description provided for @evidenceCommentsSendAudioError.
  ///
  /// In pt, this message translates to:
  /// **'Nao foi possivel enviar o audio.'**
  String get evidenceCommentsSendAudioError;

  /// No description provided for @evidenceCommentsDeleteError.
  ///
  /// In pt, this message translates to:
  /// **'Nao foi possivel excluir o comentario.'**
  String get evidenceCommentsDeleteError;

  /// No description provided for @evidenceCommentsNow.
  ///
  /// In pt, this message translates to:
  /// **'agora'**
  String get evidenceCommentsNow;

  /// No description provided for @evidenceCommentsMinutesAgo.
  ///
  /// In pt, this message translates to:
  /// **'ha {minutes} min'**
  String evidenceCommentsMinutesAgo(int minutes);

  /// No description provided for @evidenceCommentsHoursAgo.
  ///
  /// In pt, this message translates to:
  /// **'ha {hours} h'**
  String evidenceCommentsHoursAgo(int hours);

  /// No description provided for @evidenceCommentsLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao carregar comentarios: {error}'**
  String evidenceCommentsLoadError(String error);

  /// No description provided for @evidenceCommentsCount.
  ///
  /// In pt, this message translates to:
  /// **'Comentarios ({count})'**
  String evidenceCommentsCount(int count);

  /// No description provided for @evidenceCommentsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum comentario ainda.'**
  String get evidenceCommentsEmpty;

  /// No description provided for @evidenceCommentsDeleteAction.
  ///
  /// In pt, this message translates to:
  /// **'Excluir comentario'**
  String get evidenceCommentsDeleteAction;

  /// No description provided for @evidenceCommentsListenAudio.
  ///
  /// In pt, this message translates to:
  /// **'Ouvir audio'**
  String get evidenceCommentsListenAudio;

  /// No description provided for @evidenceCommentsInputHint.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar comentario...'**
  String get evidenceCommentsInputHint;

  /// No description provided for @uploadOpenSettings.
  ///
  /// In pt, this message translates to:
  /// **'Configurações'**
  String get uploadOpenSettings;

  /// No description provided for @uploadEnableLocationHint.
  ///
  /// In pt, this message translates to:
  /// **'Ative a localização nas configurações para registrar onde a foto foi tirada.'**
  String get uploadEnableLocationHint;

  /// No description provided for @uploadGpsFetching.
  ///
  /// In pt, this message translates to:
  /// **'Obtendo localização'**
  String get uploadGpsFetching;

  /// No description provided for @uploadGpsCaptured.
  ///
  /// In pt, this message translates to:
  /// **'Localização capturada'**
  String get uploadGpsCaptured;

  /// No description provided for @uploadGpsUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Sem localização'**
  String get uploadGpsUnavailable;

  /// No description provided for @uploadOfflineSavedHint.
  ///
  /// In pt, this message translates to:
  /// **'Ao confirmar, as evidências ficam salvas no aparelho e serão enviadas quando houver internet.'**
  String get uploadOfflineSavedHint;

  /// No description provided for @phaseDraftReady.
  ///
  /// In pt, this message translates to:
  /// **'Rascunho pronto: {photos} foto(s) e {videos} vídeo(s).'**
  String phaseDraftReady(int photos, int videos);

  /// No description provided for @phaseSelectAtLeastPhotoAndVideo.
  ///
  /// In pt, this message translates to:
  /// **'Selecione ao menos 1 foto e 1 vídeo.'**
  String get phaseSelectAtLeastPhotoAndVideo;

  /// No description provided for @phaseAddPhotoOrVideo.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar Foto / Vídeo'**
  String get phaseAddPhotoOrVideo;

  /// No description provided for @phaseLocalQueueSummary.
  ///
  /// In pt, this message translates to:
  /// **'Fila local: {total} arquivo(s) • {photos} foto(s) • {videos} vídeo(s)'**
  String phaseLocalQueueSummary(int total, int photos, int videos);

  /// No description provided for @phaseSignatureDoneTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conclusao assinada'**
  String get phaseSignatureDoneTitle;

  /// No description provided for @phaseSignatureTitle.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura de conclusao'**
  String get phaseSignatureTitle;

  /// No description provided for @phaseSignatureDoneSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura registrada com sucesso.'**
  String get phaseSignatureDoneSubtitle;

  /// No description provided for @phaseSignaturePendingSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Marque todo o checklist para liberar a assinatura.'**
  String get phaseSignaturePendingSubtitle;

  /// No description provided for @phaseSignConclusionAction.
  ///
  /// In pt, this message translates to:
  /// **'Assinar conclusao'**
  String get phaseSignConclusionAction;

  /// No description provided for @phaseSignSheetTitle.
  ///
  /// In pt, this message translates to:
  /// **'Assinar conclusao da fase'**
  String get phaseSignSheetTitle;

  /// No description provided for @phaseSignAboveHint.
  ///
  /// In pt, this message translates to:
  /// **'Assine acima'**
  String get phaseSignAboveHint;

  /// No description provided for @phaseResponsibleRole.
  ///
  /// In pt, this message translates to:
  /// **'Funcao: Responsavel Tecnico'**
  String get phaseResponsibleRole;

  /// No description provided for @phaseEmptySignatureError.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura vazia. Assine para continuar.'**
  String get phaseEmptySignatureError;

  /// No description provided for @phaseSignatureSavedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura registrada com sucesso'**
  String get phaseSignatureSavedSuccess;

  /// No description provided for @phaseConfirmSignatureAction.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar assinatura'**
  String get phaseConfirmSignatureAction;

  /// No description provided for @phaseAddContentTitle.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar conteúdo'**
  String get phaseAddContentTitle;

  /// No description provided for @phaseAddContentSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolha capturar com câmera ou selecionar múltiplos arquivos da galeria.'**
  String get phaseAddContentSubtitle;

  /// No description provided for @phaseCaptureMediaAction.
  ///
  /// In pt, this message translates to:
  /// **'Capturar (foto ou vídeo)'**
  String get phaseCaptureMediaAction;

  /// No description provided for @phaseGalleryMultiSelectAction.
  ///
  /// In pt, this message translates to:
  /// **'Galeria (multiseleção)'**
  String get phaseGalleryMultiSelectAction;

  /// No description provided for @phaseQueueUpdated.
  ///
  /// In pt, this message translates to:
  /// **'Fila atualizada: +{total} arquivo(s) ({photos} foto(s), {videos} vídeo(s)).'**
  String phaseQueueUpdated(int total, int photos, int videos);

  /// No description provided for @cameraSendToProject.
  ///
  /// In pt, this message translates to:
  /// **'Enviar ao projeto'**
  String get cameraSendToProject;

  /// No description provided for @cameraSendBatchToProject.
  ///
  /// In pt, this message translates to:
  /// **'Enviar {count} ao projeto'**
  String cameraSendBatchToProject(int count);

  /// No description provided for @cameraAddBatchToPhase.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar {count} à Fase'**
  String cameraAddBatchToPhase(int count);

  /// No description provided for @cameraAddMore.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar mais'**
  String get cameraAddMore;

  /// No description provided for @cameraDiscardItem.
  ///
  /// In pt, this message translates to:
  /// **'Remover este item'**
  String get cameraDiscardItem;

  /// No description provided for @cameraUploadingProgress.
  ///
  /// In pt, this message translates to:
  /// **'Enviando {current} de {total}…'**
  String cameraUploadingProgress(int current, int total);

  /// No description provided for @cameraBatchPartial.
  ///
  /// In pt, this message translates to:
  /// **'{success} enviados, {failed} falharam'**
  String cameraBatchPartial(int success, int failed);

  /// No description provided for @cameraBatchEnqueued.
  ///
  /// In pt, this message translates to:
  /// **'{count} itens na fila — a enviar em segundo plano'**
  String cameraBatchEnqueued(int count);

  /// No description provided for @projectUploadInProgress.
  ///
  /// In pt, this message translates to:
  /// **'A enviar {current} de {total}…'**
  String projectUploadInProgress(int current, int total);

  /// No description provided for @projectUploadFailed.
  ///
  /// In pt, this message translates to:
  /// **'{count} falharam — toque para repetir'**
  String projectUploadFailed(int count);

  /// No description provided for @projectUploadBackground.
  ///
  /// In pt, this message translates to:
  /// **'A enviar ficheiros em segundo plano…'**
  String get projectUploadBackground;

  /// No description provided for @projectOverviewTabProject.
  ///
  /// In pt, this message translates to:
  /// **'Projeto'**
  String get projectOverviewTabProject;

  /// No description provided for @projectOverviewSelectPhaseForMedia.
  ///
  /// In pt, this message translates to:
  /// **'Toque numa fase abaixo — a câmera envia para a fase selecionada.'**
  String get projectOverviewSelectPhaseForMedia;

  /// No description provided for @projectOverviewPhaseCompletedNoMedia.
  ///
  /// In pt, this message translates to:
  /// **'Esta fase já está concluída. Escolha outra fase.'**
  String get projectOverviewPhaseCompletedNoMedia;

  /// No description provided for @projectOverviewPhaseNoMediaStatus.
  ///
  /// In pt, this message translates to:
  /// **'Não é possível anexar mídia nesta fase no estado atual.'**
  String get projectOverviewPhaseNoMediaStatus;

  /// No description provided for @projectOverviewPhaseInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Esta fase não pertence a este projeto.'**
  String get projectOverviewPhaseInvalid;

  /// No description provided for @projectOverviewMediaSection.
  ///
  /// In pt, this message translates to:
  /// **'Mídia ({count})'**
  String projectOverviewMediaSection(int count);

  /// No description provided for @projectOverviewMediaEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há mídia'**
  String get projectOverviewMediaEmpty;

  /// No description provided for @jobTabPhases.
  ///
  /// In pt, this message translates to:
  /// **'Fases'**
  String get jobTabPhases;

  /// No description provided for @jobTabActivity.
  ///
  /// In pt, this message translates to:
  /// **'Atividade'**
  String get jobTabActivity;

  /// No description provided for @jobTabDocs.
  ///
  /// In pt, this message translates to:
  /// **'Docs'**
  String get jobTabDocs;

  /// No description provided for @jobNoPhasesRegistered.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase cadastrada'**
  String get jobNoPhasesRegistered;

  /// No description provided for @jobProjectPhasesSection.
  ///
  /// In pt, this message translates to:
  /// **'FASES DO PROJETO'**
  String get jobProjectPhasesSection;

  /// No description provided for @jobDocumentsSection.
  ///
  /// In pt, this message translates to:
  /// **'DOCUMENTOS'**
  String get jobDocumentsSection;

  /// No description provided for @jobAddDocument.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar documento'**
  String get jobAddDocument;

  /// No description provided for @jobNoDocuments.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum documento enviado'**
  String get jobNoDocuments;

  /// No description provided for @jobDocumentUploadedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Documento enviado com sucesso'**
  String get jobDocumentUploadedSuccess;

  /// No description provided for @jobDocumentTypeContract.
  ///
  /// In pt, this message translates to:
  /// **'Contrato'**
  String get jobDocumentTypeContract;

  /// No description provided for @jobDocumentTypeInspection.
  ///
  /// In pt, this message translates to:
  /// **'Laudo'**
  String get jobDocumentTypeInspection;

  /// No description provided for @jobDocumentTypeWorkOrder.
  ///
  /// In pt, this message translates to:
  /// **'Ordem de serviço'**
  String get jobDocumentTypeWorkOrder;

  /// No description provided for @jobDocumentTypeOther.
  ///
  /// In pt, this message translates to:
  /// **'Outro'**
  String get jobDocumentTypeOther;

  /// No description provided for @jobDocumentPreviewTitle.
  ///
  /// In pt, this message translates to:
  /// **'Preview'**
  String get jobDocumentPreviewTitle;

  /// No description provided for @nativeCameraNoCameraFound.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma camera encontrada.'**
  String get nativeCameraNoCameraFound;

  /// No description provided for @nativeCameraOpenFailed.
  ///
  /// In pt, this message translates to:
  /// **'Nao foi possivel abrir a camera.'**
  String get nativeCameraOpenFailed;

  /// No description provided for @nativeCameraInitFailed.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao inicializar a camera.'**
  String get nativeCameraInitFailed;

  /// No description provided for @nativeCameraCapturePhotoError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao capturar foto.'**
  String get nativeCameraCapturePhotoError;

  /// No description provided for @nativeCameraDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get nativeCameraDone;

  /// No description provided for @nativeCameraBack.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get nativeCameraBack;

  /// No description provided for @timerSectionLabel.
  ///
  /// In pt, this message translates to:
  /// **'TEMPO NA OBRA'**
  String get timerSectionLabel;

  /// No description provided for @timerStart.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar execução'**
  String get timerStart;

  /// No description provided for @timerPause.
  ///
  /// In pt, this message translates to:
  /// **'Pausar'**
  String get timerPause;

  /// No description provided for @timerResume.
  ///
  /// In pt, this message translates to:
  /// **'Retomar'**
  String get timerResume;

  /// No description provided for @timerComplete.
  ///
  /// In pt, this message translates to:
  /// **'Concluir fase'**
  String get timerComplete;

  /// No description provided for @timerInsideSite.
  ///
  /// In pt, this message translates to:
  /// **'Na obra'**
  String get timerInsideSite;

  /// No description provided for @timerOutsideSite.
  ///
  /// In pt, this message translates to:
  /// **'Fora da obra — pausado'**
  String get timerOutsideSite;

  /// No description provided for @timerLocationUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Localização desconhecida'**
  String get timerLocationUnknown;

  /// No description provided for @timerStatusIdle.
  ///
  /// In pt, this message translates to:
  /// **'Pronto para começar'**
  String get timerStatusIdle;

  /// No description provided for @timerStatusRunning.
  ///
  /// In pt, this message translates to:
  /// **'A correr'**
  String get timerStatusRunning;

  /// No description provided for @timerStatusPausedManual.
  ///
  /// In pt, this message translates to:
  /// **'Pausado manualmente'**
  String get timerStatusPausedManual;

  /// No description provided for @timerStatusPausedGeofence.
  ///
  /// In pt, this message translates to:
  /// **'Pausado — afastou-se da obra'**
  String get timerStatusPausedGeofence;

  /// No description provided for @timerStatusClosing.
  ///
  /// In pt, this message translates to:
  /// **'A guardar...'**
  String get timerStatusClosing;

  /// No description provided for @timerStatusStarting.
  ///
  /// In pt, this message translates to:
  /// **'A iniciar...'**
  String get timerStatusStarting;

  /// No description provided for @timerPermissionRequired.
  ///
  /// In pt, this message translates to:
  /// **'Conceder localização SEMPRE para cronometrar'**
  String get timerPermissionRequired;

  /// No description provided for @timerPermissionGrant.
  ///
  /// In pt, this message translates to:
  /// **'Conceder permissão'**
  String get timerPermissionGrant;

  /// No description provided for @timerOfflineQueued.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 evento por sincronizar} other{{count} eventos por sincronizar}}'**
  String timerOfflineQueued(int count);

  /// No description provided for @timerSyncedAllUp.
  ///
  /// In pt, this message translates to:
  /// **'Tudo sincronizado'**
  String get timerSyncedAllUp;

  /// No description provided for @timerNoGeofenceConfigured.
  ///
  /// In pt, this message translates to:
  /// **'Esta obra não tem geofence configurado. Contacte o admin.'**
  String get timerNoGeofenceConfigured;

  /// No description provided for @timerAskAdmin.
  ///
  /// In pt, this message translates to:
  /// **'Pedir ao admin'**
  String get timerAskAdmin;

  /// No description provided for @timerSegmentsLabel.
  ///
  /// In pt, this message translates to:
  /// **'Segmentos'**
  String get timerSegmentsLabel;

  /// No description provided for @timerOpenedAt.
  ///
  /// In pt, this message translates to:
  /// **'Iniciado às {time}'**
  String timerOpenedAt(String time);

  /// No description provided for @timerStopConfirmTitle.
  ///
  /// In pt, this message translates to:
  /// **'Concluir fase?'**
  String get timerStopConfirmTitle;

  /// No description provided for @timerStopConfirmBody.
  ///
  /// In pt, this message translates to:
  /// **'O cronômetro será fechado e a fase passará para revisão. Esta acção não pode ser desfeita.'**
  String get timerStopConfirmBody;

  /// No description provided for @timerStopConfirmAction.
  ///
  /// In pt, this message translates to:
  /// **'Concluir fase'**
  String get timerStopConfirmAction;

  /// No description provided for @timerErrorTitle.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível iniciar'**
  String get timerErrorTitle;

  /// No description provided for @timerErrorAnotherActive.
  ///
  /// In pt, this message translates to:
  /// **'Outra fase está activa. Conclua-a antes de iniciar esta.'**
  String get timerErrorAnotherActive;

  /// No description provided for @timerGoToActivePhase.
  ///
  /// In pt, this message translates to:
  /// **'Ir para fase'**
  String get timerGoToActivePhase;

  /// No description provided for @timerErrorLocationUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'GPS indisponível. Verifique se a localização está activa.'**
  String get timerErrorLocationUnavailable;

  /// No description provided for @timerErrorNotAuthenticated.
  ///
  /// In pt, this message translates to:
  /// **'Sessão expirada. Entre novamente.'**
  String get timerErrorNotAuthenticated;

  /// No description provided for @timerErrorOutsideGeofence.
  ///
  /// In pt, this message translates to:
  /// **'Você está fora do raio da obra. Aproxime-se para iniciar.'**
  String get timerErrorOutsideGeofence;

  /// No description provided for @timerErrorOutsideGeofenceDist.
  ///
  /// In pt, this message translates to:
  /// **'Você está a {dist} m da obra (máx {max} m). Aproxime-se para iniciar.'**
  String timerErrorOutsideGeofenceDist(String dist, String max);

  /// No description provided for @timerErrorNotAssigned.
  ///
  /// In pt, this message translates to:
  /// **'Você não está mais atribuído a esta fase. Fale com o gestor.'**
  String get timerErrorNotAssigned;

  /// No description provided for @timerErrorPhaseInvalidStatus.
  ///
  /// In pt, this message translates to:
  /// **'Esta fase não pode ser iniciada no momento. Atualize a página.'**
  String get timerErrorPhaseInvalidStatus;

  /// No description provided for @errorWrongCredentials.
  ///
  /// In pt, this message translates to:
  /// **'E-mail ou senha incorretos. Verifique e tente novamente.'**
  String get errorWrongCredentials;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In pt, this message translates to:
  /// **'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.'**
  String get errorEmailNotConfirmed;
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
