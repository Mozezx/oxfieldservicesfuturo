// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appTitle => 'OX Inspecteur';

  @override
  String get navHome => 'Thuis';

  @override
  String get navMap => 'Kaart';

  @override
  String get navReviews => 'Reviews';

  @override
  String get navNotifications => 'Notif.';

  @override
  String get navProfile => 'Profiel';

  @override
  String get navActivePhases => 'Actief';

  @override
  String get languageSelectorTitle => 'Taal';

  @override
  String get themeToggleLight => 'Licht thema';

  @override
  String get themeToggleDark => 'Donker thema';

  @override
  String get loginTitle => 'Inloggen';

  @override
  String get loginEmailLabel => 'E-mail';

  @override
  String get loginPasswordLabel => 'Wachtwoord';

  @override
  String get loginButton => 'Inloggen';

  @override
  String get logoutButton => 'Uitloggen';

  @override
  String get errorGeneric => 'Er is iets misgegaan. Probeer het opnieuw.';

  @override
  String get errorNoInternet => 'Geen internetverbinding.';

  @override
  String get errorNotFound => 'Niet gevonden.';

  @override
  String get errorUnauthorized => 'Toegang geweigerd.';

  @override
  String get errorServerError => 'Serverfout. Probeer het later opnieuw.';

  @override
  String get emptyStateNoReviews => 'Geen openstaande reviews.';

  @override
  String get emptyStateNoNotifications => 'Geen meldingen.';

  @override
  String get emptyStateNoActivePhases => 'Geen fasen momenteel in uitvoering.';

  @override
  String get emptyStateNoMapData => 'Geen locatiegegevens beschikbaar.';

  @override
  String get phaseStatusInProgress => 'Bezig';

  @override
  String get phaseStatusCompleted => 'Voltooid';

  @override
  String get phaseStatusPending => 'In afwachting';

  @override
  String get activePhasesSectionTitle => 'Actieve Fasen';

  @override
  String get activePhasesMapTitle => 'Faselocaties';

  @override
  String get reviewScreenTitle => 'Fase Review';

  @override
  String get profileScreenTitle => 'Profiel';

  @override
  String get notificationsScreenTitle => 'Meldingen';

  @override
  String get retry => 'Opnieuw proberen';

  @override
  String get markAllRead => 'Alles als gelezen markeren';

  @override
  String get qualityControl => 'Kwaliteitscontrole';

  @override
  String get pending => 'In afwachting';

  @override
  String get withGps => 'Met GPS';

  @override
  String get allReviewedMessage =>
      'Alle fasen beoordeeld!\nGeen openstaande items op dit moment.';

  @override
  String get awaitingReview => 'Wacht op beoordeling';

  @override
  String seeAll(int count) {
    return 'Zie alle ($count)';
  }

  @override
  String get tabList => 'Lijst';

  @override
  String get tabMap => 'Kaart';

  @override
  String get noLocationAvailable => 'Geen locatie';

  @override
  String get startedAt => 'Gestart';

  @override
  String get worker => 'Werknemer';

  @override
  String get phase => 'Fase';

  @override
  String get project => 'Project';

  @override
  String get summary => 'Samenvatting';

  @override
  String get pendingReviews => 'Openstaande Reviews';

  @override
  String get noPhaseGps => 'Geen fasen met GPS-coördinaten';

  @override
  String get cancel => 'Annuleren';

  @override
  String get approve => 'Goedkeuren';

  @override
  String get reject => 'Afwijzen';

  @override
  String get approvePhaseTitle => 'Fase goedkeuren?';

  @override
  String get rejectPhaseTitle => 'Fase afwijzen?';

  @override
  String get approvePhaseConfirm =>
      'De fase wordt als voltooid gemarkeerd en de werknemer wordt op de hoogte gesteld.';

  @override
  String get rejectPhaseConfirm =>
      'De fase wordt teruggestuurd naar de werknemer om te corrigeren met uw opmerking.';

  @override
  String get rejectCommentRequired =>
      'Schrijf de reden voor afwijzing voordat u doorgaat.';

  @override
  String get approvedSuccess => 'Fase succesvol goedgekeurd!';

  @override
  String get rejectedSuccess => 'Fase teruggestuurd voor correctie.';

  @override
  String get inspectorCommentTitle => 'Opmerking van de inspecteur';

  @override
  String get commentNote =>
      'Optioneel voor goedkeuring · Verplicht voor afwijzing';

  @override
  String get commentHint =>
      'Beschrijf wat u heeft geobserveerd of de reden voor afwijzing...';

  @override
  String get noReviewsWaiting => 'Geen fasen wachten op beoordeling';

  @override
  String evidences(int count) {
    return '$count bewijs(en)';
  }

  @override
  String get inspectPhase => 'Fase inspecteren';

  @override
  String get mapTitle => 'Projectkaart';

  @override
  String get projectsInExecution => 'Projecten in uitvoering';

  @override
  String get seeActivePhases => 'Zie actieve fasen';
}
