// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appTitle => 'OX Admin';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navProjects => 'Projecten';

  @override
  String get navWorkers => 'Workers';

  @override
  String get navCrews => 'Teams';

  @override
  String get navPayments => 'Betalingen';

  @override
  String get navSettings => 'Instellingen';

  @override
  String get loginTitle => 'OX Admin';

  @override
  String get loginSubtitle => 'Open je beheerderspaneel';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Wachtwoord';

  @override
  String get signIn => 'Inloggen';

  @override
  String errorAdminSessionValidation(Object code) {
    return 'Adminsessie valideren mislukt ($code).';
  }

  @override
  String get errorNoAdminPermission => 'Je account heeft geen adminrechten.';

  @override
  String get errorRequiredEmail => 'Voer e-mail in';

  @override
  String get errorInvalidEmail => 'Ongeldige e-mail';

  @override
  String get errorRequiredPassword => 'Voer wachtwoord in';

  @override
  String get errorShortPassword => 'Wachtwoord te kort';

  @override
  String get settingsTitle => 'Instellingen';

  @override
  String get language => 'Taal';

  @override
  String get selectLanguage => 'Selecteer app-taal';

  @override
  String get dashboardSummary => 'Overzicht';

  @override
  String get dashboardWorkersActive => 'Actieve workers';

  @override
  String get dashboardPendingPayments => 'Openstaande betalingen';

  @override
  String get dashboardUnread => 'Ongelezen';

  @override
  String get dashboardQuickAccess => 'Snelle toegang';

  @override
  String get dashboardNewProject => 'Nieuw project';

  @override
  String get dashboardSendNotification => 'Melding versturen';

  @override
  String get dashboardRecentProjects => 'Recente projecten';

  @override
  String errorLoadProjects(Object error) {
    return 'Projecten laden mislukt: $error';
  }

  @override
  String get noRecentProjects => 'Geen recente projecten.';

  @override
  String get projectsTitle => 'Projecten';

  @override
  String get search => 'Zoeken';

  @override
  String get projectsSearchHint => 'Op titel, id of locatie';

  @override
  String statusLabel(Object status) {
    return 'Status: $status';
  }

  @override
  String get quickActions => 'Snelle acties';

  @override
  String get inviteClient => 'Klant uitnodigen';

  @override
  String get projectTitleFallback => 'Project';

  @override
  String errorLoadProject(Object error) {
    return 'Project laden mislukt: $error';
  }

  @override
  String get newProject => 'Nieuw Project';

  @override
  String get stepClient => 'Klant';

  @override
  String get stepProject => 'Project';

  @override
  String get stepPhases => 'Fasen';

  @override
  String get stepReview => 'Controle';

  @override
  String get clientLabel => 'Klant';

  @override
  String get unregistered => 'Niet geregistreerd';

  @override
  String get clientName => 'Klantnaam';

  @override
  String get clientPhone => 'Klanttelefoon';

  @override
  String clientResolved(Object name, Object kind) {
    return 'Klant: $name ($kind)';
  }

  @override
  String get kindNew => 'nieuw';

  @override
  String get kindExisting => 'bestaand';

  @override
  String get searching => 'Zoeken...';

  @override
  String get searchClient => 'Klant zoeken';

  @override
  String get title => 'Titel';

  @override
  String get location => 'Locatie';

  @override
  String get budget => 'Budget';

  @override
  String get deadline => 'Deadline';

  @override
  String get back => 'Terug';

  @override
  String get next => 'Volgende';

  @override
  String get phaseName => 'Fasenaam';

  @override
  String get amount => 'Bedrag';

  @override
  String phasesTotalDiffers(Object phasesTotal, Object budget) {
    return 'Totaal fasen ($phasesTotal) verschilt van budget ($budget).';
  }

  @override
  String get addPhase => 'Fase toevoegen';

  @override
  String get review => 'Controle';

  @override
  String get phases => 'Fasen';

  @override
  String get createAndSubmit => 'Aanmaken en versturen';

  @override
  String get disabledSaveDraft => 'Uit = Concept opslaan';

  @override
  String get creating => 'Aanmaken...';

  @override
  String get createSubmit => 'Aanmaken en versturen';

  @override
  String get saveDraft => 'Concept opslaan';

  @override
  String errorLookupClient(Object error) {
    return 'Fout bij zoeken/aanmaken klant: $error';
  }

  @override
  String get workersTitle => 'Workers';

  @override
  String get workersSearchHint => 'Naam, id of skill';

  @override
  String get all => 'Alle';

  @override
  String get available => 'Beschikbaar';

  @override
  String get unavailable => 'Niet beschikbaar';

  @override
  String get workerAvailableShort => 'Beschikbaar';

  @override
  String get workerUnavailableShort => 'Niet beschikbaar';

  @override
  String ratingLabel(Object rating) {
    return 'Rating $rating';
  }

  @override
  String errorLoadWorkers(Object error) {
    return 'Workers laden mislukt: $error';
  }

  @override
  String ratingDetail(Object rating) {
    return 'Rating: $rating';
  }

  @override
  String availabilityDetail(Object value) {
    return 'Beschikbaarheid: $value';
  }

  @override
  String skillsDetail(Object value) {
    return 'Skills: $value';
  }

  @override
  String get noSkills => 'Geen skills';

  @override
  String errorGeneric(Object error) {
    return 'Fout: $error';
  }

  @override
  String get errorOffline =>
      'Geen internetverbinding. Controleer je netwerk en probeer opnieuw.';

  @override
  String get errorTimeout => 'De verbinding duurde te lang. Probeer opnieuw.';

  @override
  String get errorServerUnavailable =>
      'De service is tijdelijk niet beschikbaar. Probeer opnieuw.';

  @override
  String get errorApiFailed =>
      'We konden deze actie nu niet voltooien. Probeer opnieuw.';

  @override
  String get errorUnauthorized => 'Je sessie is verlopen. Log opnieuw in.';

  @override
  String get errorForbidden =>
      'Je hebt geen toestemming om deze actie uit te voeren.';

  @override
  String get errorNotFound => 'We konden de gevraagde gegevens niet vinden.';

  @override
  String get errorTryAgain => 'Opnieuw proberen';

  @override
  String get paymentsTitle => 'Betalingen';

  @override
  String get paymentsSearchHint => 'Project of id';

  @override
  String get untitledProject => 'Project zonder titel';

  @override
  String errorLoadPayments(Object error) {
    return 'Betalingen laden mislukt: $error';
  }

  @override
  String get notificationsTitle => 'Meldingen';

  @override
  String unreadCount(Object count) {
    return 'Ongelezen: $count';
  }

  @override
  String get markAllRead => 'Alles als gelezen markeren';

  @override
  String get markRead => 'Als gelezen markeren';

  @override
  String errorLoadNotifications(Object error) {
    return 'Meldingen laden mislukt: $error';
  }

  @override
  String get sendNotificationTitle => 'Melding Versturen';

  @override
  String get byRole => 'Op rol';

  @override
  String get byUser => 'Op gebruiker';

  @override
  String get role => 'Rol';

  @override
  String get allWorkers => 'Alle workers';

  @override
  String get allClients => 'Alle clients';

  @override
  String get allAdmins => 'Alle admins';

  @override
  String get userEmail => 'Gebruikers-e-mail';

  @override
  String get notificationType => 'Type (NotificationType)';

  @override
  String get messageTitle => 'Titel';

  @override
  String get messageBody => 'Bericht';

  @override
  String get sending => 'Versturen...';

  @override
  String get send => 'Versturen';

  @override
  String matchingTitle(Object projectId) {
    return 'Matching #$projectId';
  }

  @override
  String get assign => 'Toewijzen';

  @override
  String errorLoadMatching(Object error) {
    return 'Matching laden mislukt: $error';
  }

  @override
  String get toolsTitle => 'Tools';

  @override
  String get noCategory => 'Geen categorie';

  @override
  String errorLoadTools(Object error) {
    return 'Tools laden mislukt: $error';
  }

  @override
  String get newTool => 'Nieuwe Tool';

  @override
  String editTool(Object id) {
    return 'Tool Bewerken #$id';
  }

  @override
  String get toolFormDescription =>
      'Formulier met naam, categorie en afbeelding upload.';

  @override
  String get categoriesTitle => 'Categorieen';

  @override
  String get categoriesDescription => 'Inline CRUD voor toolcategorieen.';

  @override
  String get checkoutsTitle => 'Checkouts';

  @override
  String get checkoutsDescription => 'Tools die momenteel bij workers zijn.';

  @override
  String get skillsTitle => 'Skills';

  @override
  String errorLoadSkills(Object error) {
    return 'Skills laden mislukt: $error';
  }

  @override
  String get matchingCurrentTeam => 'Huidige team';

  @override
  String get matchingAddWorker => 'Worker toevoegen';

  @override
  String get matchingRemove => 'Verwijderen';

  @override
  String get matchingRoleLead => 'Lead worker';

  @override
  String get matchingRoleField => 'Field worker';

  @override
  String get matchingRoleSupervisor => 'Supervisor';

  @override
  String get matchingChooseRole => 'Rol';

  @override
  String get matchingConfirmAssign => 'Bevestigen';

  @override
  String get matchingTeamLocked =>
      'Het team kan niet worden gewijzigd: er is al een fase gestart of afgerond.';

  @override
  String get matchingClosedProject =>
      'Project gesloten; toewijzingen kunnen niet worden gewijzigd.';

  @override
  String get actionCancel => 'Annuleren';

  @override
  String get workerVisibilityTitle => 'Projectzichtbaarheid';

  @override
  String get workerVisibilityStandard =>
      'Standard — ziet alle beschikbare projecten';

  @override
  String get workerVisibilityRestricted =>
      'Restricted — alleen toegewezen projecten';

  @override
  String dashboardProjectsNoWorkers(Object count) {
    return '$count actieve projecten zonder toegewezen workers';
  }

  @override
  String workerActiveProjectsCount(Object count) {
    return '$count projecten';
  }

  @override
  String get projectsFilterNoWorkers => 'Geen workers';

  @override
  String get crewsTitle => 'Teams';

  @override
  String get crewsNameLabel => 'Naam';

  @override
  String get crewsDescriptionLabel => 'Beschrijving (optioneel)';

  @override
  String get crewsNewTeam => 'Nieuw team';

  @override
  String get crewsDeleteTeam => 'Team verwijderen';

  @override
  String crewsDeleteConfirm(Object name) {
    return 'Team \"$name\" verwijderen? Dit kan niet ongedaan worden gemaakt.';
  }

  @override
  String get crewsEmpty =>
      'Nog geen teams. Maak er een om workers te groeperen.';

  @override
  String errorLoadCrews(Object error) {
    return 'Teams laden mislukt: $error';
  }

  @override
  String get crewsMembersSection => 'Leden';

  @override
  String get crewsAddMember => 'Lid toevoegen';

  @override
  String get crewsNoMembers => 'Geen leden in dit team.';

  @override
  String crewsMemberCount(Object count) {
    return '$count leden';
  }

  @override
  String get crewsNoWorkersToAdd => 'Geen workers om toe te voegen.';

  @override
  String get matchingTabIndividual => 'Individuele worker';

  @override
  String get matchingTabCrew => 'Team';

  @override
  String get matchingRoleForAll => 'Rol voor iedereen';

  @override
  String matchingCrewAssignResult(int assigned, int dup, int unavail) {
    return 'Toegewezen: $assigned. Overgeslagen (al op project): $dup. Overgeslagen (niet beschikbaar): $unavail.';
  }

  @override
  String get matchingCrewEmptyHint => 'Maak teams via het tabblad Teams.';
}
