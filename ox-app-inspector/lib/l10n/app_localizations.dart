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
  /// **'OX Inspetor'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get navHome;

  /// No description provided for @navMap.
  ///
  /// In pt, this message translates to:
  /// **'Mapa'**
  String get navMap;

  /// No description provided for @navReviews.
  ///
  /// In pt, this message translates to:
  /// **'Revisões'**
  String get navReviews;

  /// No description provided for @navNotifications.
  ///
  /// In pt, this message translates to:
  /// **'Notif.'**
  String get navNotifications;

  /// No description provided for @navProfile.
  ///
  /// In pt, this message translates to:
  /// **'Perfil'**
  String get navProfile;

  /// No description provided for @navActivePhases.
  ///
  /// In pt, this message translates to:
  /// **'Em Execução'**
  String get navActivePhases;

  /// No description provided for @languageSelectorTitle.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get languageSelectorTitle;

  /// No description provided for @themeToggleLight.
  ///
  /// In pt, this message translates to:
  /// **'Tema Claro'**
  String get themeToggleLight;

  /// No description provided for @themeToggleDark.
  ///
  /// In pt, this message translates to:
  /// **'Tema Escuro'**
  String get themeToggleDark;

  /// No description provided for @loginTitle.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get loginTitle;

  /// No description provided for @loginEmailLabel.
  ///
  /// In pt, this message translates to:
  /// **'E-mail'**
  String get loginEmailLabel;

  /// No description provided for @loginPasswordLabel.
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get loginPasswordLabel;

  /// No description provided for @loginButton.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get loginButton;

  /// No description provided for @logoutButton.
  ///
  /// In pt, this message translates to:
  /// **'Sair'**
  String get logoutButton;

  /// No description provided for @errorGeneric.
  ///
  /// In pt, this message translates to:
  /// **'Algo deu errado. Tente novamente.'**
  String get errorGeneric;

  /// No description provided for @errorNoInternet.
  ///
  /// In pt, this message translates to:
  /// **'Sem conexão com a internet.'**
  String get errorNoInternet;

  /// No description provided for @errorNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Não encontrado.'**
  String get errorNotFound;

  /// No description provided for @errorUnauthorized.
  ///
  /// In pt, this message translates to:
  /// **'Acesso negado.'**
  String get errorUnauthorized;

  /// No description provided for @errorServerError.
  ///
  /// In pt, this message translates to:
  /// **'Erro no servidor. Tente mais tarde.'**
  String get errorServerError;

  /// No description provided for @emptyStateNoReviews.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma revisão pendente.'**
  String get emptyStateNoReviews;

  /// No description provided for @emptyStateNoNotifications.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma notificação.'**
  String get emptyStateNoNotifications;

  /// No description provided for @emptyStateNoActivePhases.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase em execução no momento.'**
  String get emptyStateNoActivePhases;

  /// No description provided for @emptyStateNoMapData.
  ///
  /// In pt, this message translates to:
  /// **'Sem dados de localização disponíveis.'**
  String get emptyStateNoMapData;

  /// No description provided for @phaseStatusInProgress.
  ///
  /// In pt, this message translates to:
  /// **'Em andamento'**
  String get phaseStatusInProgress;

  /// No description provided for @phaseStatusCompleted.
  ///
  /// In pt, this message translates to:
  /// **'Concluída'**
  String get phaseStatusCompleted;

  /// No description provided for @phaseStatusPending.
  ///
  /// In pt, this message translates to:
  /// **'Pendente'**
  String get phaseStatusPending;

  /// No description provided for @activePhasesSectionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fases em Execução'**
  String get activePhasesSectionTitle;

  /// No description provided for @activePhasesMapTitle.
  ///
  /// In pt, this message translates to:
  /// **'Localização das Fases'**
  String get activePhasesMapTitle;

  /// No description provided for @reviewScreenTitle.
  ///
  /// In pt, this message translates to:
  /// **'Revisão de Fase'**
  String get reviewScreenTitle;

  /// No description provided for @profileScreenTitle.
  ///
  /// In pt, this message translates to:
  /// **'Perfil'**
  String get profileScreenTitle;

  /// No description provided for @notificationsScreenTitle.
  ///
  /// In pt, this message translates to:
  /// **'Notificações'**
  String get notificationsScreenTitle;

  /// No description provided for @retry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get retry;

  /// No description provided for @markAllRead.
  ///
  /// In pt, this message translates to:
  /// **'Marcar todas como lidas'**
  String get markAllRead;

  /// No description provided for @qualityControl.
  ///
  /// In pt, this message translates to:
  /// **'Controlo de Qualidade'**
  String get qualityControl;

  /// No description provided for @pending.
  ///
  /// In pt, this message translates to:
  /// **'Pendentes'**
  String get pending;

  /// No description provided for @withGps.
  ///
  /// In pt, this message translates to:
  /// **'Com GPS'**
  String get withGps;

  /// No description provided for @allReviewedMessage.
  ///
  /// In pt, this message translates to:
  /// **'Todas as fases revisadas!\nNenhuma pendência no momento.'**
  String get allReviewedMessage;

  /// No description provided for @awaitingReview.
  ///
  /// In pt, this message translates to:
  /// **'Aguardando revisão'**
  String get awaitingReview;

  /// No description provided for @seeAll.
  ///
  /// In pt, this message translates to:
  /// **'Ver todas ({count})'**
  String seeAll(int count);

  /// No description provided for @tabList.
  ///
  /// In pt, this message translates to:
  /// **'Lista'**
  String get tabList;

  /// No description provided for @tabMap.
  ///
  /// In pt, this message translates to:
  /// **'Mapa'**
  String get tabMap;

  /// No description provided for @noLocationAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Sem localização'**
  String get noLocationAvailable;

  /// No description provided for @startedAt.
  ///
  /// In pt, this message translates to:
  /// **'Iniciou'**
  String get startedAt;

  /// No description provided for @worker.
  ///
  /// In pt, this message translates to:
  /// **'Worker'**
  String get worker;

  /// No description provided for @phase.
  ///
  /// In pt, this message translates to:
  /// **'Fase'**
  String get phase;

  /// No description provided for @project.
  ///
  /// In pt, this message translates to:
  /// **'Projeto'**
  String get project;

  /// No description provided for @summary.
  ///
  /// In pt, this message translates to:
  /// **'Resumo'**
  String get summary;

  /// No description provided for @pendingReviews.
  ///
  /// In pt, this message translates to:
  /// **'Revisões Pendentes'**
  String get pendingReviews;

  /// No description provided for @noPhaseGps.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase tem coordenadas GPS'**
  String get noPhaseGps;

  /// No description provided for @cancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @approve.
  ///
  /// In pt, this message translates to:
  /// **'Aprovar'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In pt, this message translates to:
  /// **'Rejeitar'**
  String get reject;

  /// No description provided for @approvePhaseTitle.
  ///
  /// In pt, this message translates to:
  /// **'Aprovar fase?'**
  String get approvePhaseTitle;

  /// No description provided for @rejectPhaseTitle.
  ///
  /// In pt, this message translates to:
  /// **'Rejeitar fase?'**
  String get rejectPhaseTitle;

  /// No description provided for @approvePhaseConfirm.
  ///
  /// In pt, this message translates to:
  /// **'A fase será marcada como concluída e o worker será notificado.'**
  String get approvePhaseConfirm;

  /// No description provided for @rejectPhaseConfirm.
  ///
  /// In pt, this message translates to:
  /// **'A fase será devolvida para o worker corrigir com o seu comentário.'**
  String get rejectPhaseConfirm;

  /// No description provided for @rejectCommentRequired.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o motivo da rejeição antes de continuar.'**
  String get rejectCommentRequired;

  /// No description provided for @approvedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Fase aprovada com sucesso!'**
  String get approvedSuccess;

  /// No description provided for @rejectedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Fase devolvida para correção.'**
  String get rejectedSuccess;

  /// No description provided for @inspectorCommentTitle.
  ///
  /// In pt, this message translates to:
  /// **'Comentário do inspetor'**
  String get inspectorCommentTitle;

  /// No description provided for @commentNote.
  ///
  /// In pt, this message translates to:
  /// **'Opcional para aprovação · Obrigatório para rejeição'**
  String get commentNote;

  /// No description provided for @commentHint.
  ///
  /// In pt, this message translates to:
  /// **'Descreva o que observou ou o motivo da rejeição...'**
  String get commentHint;

  /// No description provided for @noReviewsWaiting.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fase aguardando revisão'**
  String get noReviewsWaiting;

  /// No description provided for @evidences.
  ///
  /// In pt, this message translates to:
  /// **'{count} evidência(s)'**
  String evidences(int count);

  /// No description provided for @inspectPhase.
  ///
  /// In pt, this message translates to:
  /// **'Inspecionar fase'**
  String get inspectPhase;

  /// No description provided for @mapTitle.
  ///
  /// In pt, this message translates to:
  /// **'Mapa de Obras'**
  String get mapTitle;

  /// No description provided for @projectsInExecution.
  ///
  /// In pt, this message translates to:
  /// **'Projetos em execução'**
  String get projectsInExecution;

  /// No description provided for @seeActivePhases.
  ///
  /// In pt, this message translates to:
  /// **'Ver fases ativas'**
  String get seeActivePhases;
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
