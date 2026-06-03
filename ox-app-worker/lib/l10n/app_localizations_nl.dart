// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get agentTitle => 'OX-assistent';

  @override
  String get agentSubtitle => 'Hulp in het veld';

  @override
  String get agentNewChat => 'Nieuw gesprek';

  @override
  String get agentHistory => 'Geschiedenis';

  @override
  String get agentClose => 'Sluiten';

  @override
  String get agentEmptyTitle => 'Hoi! Hoe kan ik helpen?';

  @override
  String get agentEmptyHint => 'Vraag naar je klussen, planning of betalingen.';

  @override
  String get agentSuggestion1 => 'Aan welke klussen ben ik toegewezen?';

  @override
  String get agentSuggestion2 => 'Wat is mijn planning vandaag?';

  @override
  String get agentSuggestion3 => 'Hoeveel ben ik deze maand betaald?';

  @override
  String agentUsingTool(String tool) {
    return '$tool wordt geraadpleegd…';
  }

  @override
  String get agentThinking => 'Aan het denken…';

  @override
  String get agentLoadingThreads => 'Gesprekken laden…';

  @override
  String get agentNoThreads => 'Nog geen gesprekken.';

  @override
  String get agentConfirmLabel => 'Actie bevestigen';

  @override
  String get agentConfirmGeneric => 'Deze actie bevestigen?';

  @override
  String get agentConfirm => 'Bevestigen';

  @override
  String get agentCancel => 'Annuleren';

  @override
  String get agentPlaceholder => 'Typ een bericht…';

  @override
  String get agentPlaceholderPending => 'Bevestig de actie hierboven…';

  @override
  String get agentMicRecording => 'Opnemen… tik om te stoppen';

  @override
  String get agentFeedbackTooltip => 'Feedback sturen (op scherm tekenen)';

  @override
  String get agentAttach => 'Afbeelding toevoegen';

  @override
  String get agentMicStart => 'Spraak opnemen';

  @override
  String get agentMicStop => 'Opname stoppen';

  @override
  String get agentAttachError => 'Kon de afbeelding niet uploaden.';

  @override
  String get agentMicError => 'Transcriptie mislukt.';

  @override
  String get agentMicDenied => 'Sta de microfoon toe om spraak te gebruiken.';

  @override
  String get feedbackDrawHint => 'Teken op het scherm om iets aan te wijzen';

  @override
  String get feedbackUndo => 'Ongedaan maken';

  @override
  String get feedbackClear => 'Wissen';

  @override
  String get feedbackCancel => 'Annuleren';

  @override
  String get feedbackDone => 'Klaar';

  @override
  String get feedbackComposerTitle => 'Feedback sturen';

  @override
  String get feedbackNoShot => 'Geen schermafbeelding — schrijf je notitie.';

  @override
  String get feedbackNoteLabel => 'Jouw notitie';

  @override
  String get feedbackNotePlaceholder =>
      'Wat vind je? Wat is fout of kan beter?';

  @override
  String get feedbackThemeLabel => 'Onderwerp (optioneel)';

  @override
  String get feedbackThemePlaceholder => 'AI-suggestie als je dit leeg laat';

  @override
  String get feedbackSubmitError => 'Verzenden mislukt. Probeer opnieuw.';

  @override
  String get feedbackSubmit => 'Feedback sturen';

  @override
  String get feedbackSavedTitle => 'Feedback verzonden!';

  @override
  String get feedbackSavedHint => 'Bedankt — het team bekijkt het.';

  @override
  String get feedbackClose => 'Sluiten';

  @override
  String get appTitle => 'OX Werknemer';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Wachtwoord';

  @override
  String get errorFieldRequired => 'Verplicht veld';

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
  String get errorInvalidEmail => 'Ongeldig e-mailadres';

  @override
  String get errorPasswordShort => 'Minimaal 6 tekens';

  @override
  String get errorPasswordMismatch => 'Wachtwoorden komen niet overeen';

  @override
  String commonErrorWithMessage(String message) {
    return 'Fout: $message';
  }

  @override
  String get commonCancel => 'Annuleren';

  @override
  String get commonConfirm => 'Bevestigen';

  @override
  String get loginSubtitle => 'Inloggen op je werknemersaccount';

  @override
  String get loginButton => 'Inloggen';

  @override
  String get loginForgotPassword => 'Wachtwoord vergeten?';

  @override
  String get loginOrContinueWith => 'of ga verder met';

  @override
  String get loginNoAccount => 'Geen account? ';

  @override
  String get loginRegisterLink => 'Registreer je';

  @override
  String get registerTitle => 'Werknemersaccount aanmaken';

  @override
  String get registerNameLabel => 'Volledige naam';

  @override
  String get registerConfirmPasswordLabel => 'Wachtwoord bevestigen';

  @override
  String get registerButton => 'Account aanmaken';

  @override
  String get registerHasAccount => 'Ik heb al een account';

  @override
  String get registerWorkerBadge => 'Werknemersaccount';

  @override
  String get forgotPasswordTitle => 'Wachtwoord vergeten?';

  @override
  String get forgotPasswordSubtitle =>
      'Voer je e-mailadres in en we sturen je een link om je wachtwoord opnieuw in te stellen.';

  @override
  String get forgotPasswordSendButton => 'Resetlink versturen';

  @override
  String get forgotPasswordSuccessTitle => 'E-mail verzonden!';

  @override
  String forgotPasswordSuccessBody(String email) {
    return 'Controleer je inbox op $email en klik op de link om je wachtwoord opnieuw in te stellen.';
  }

  @override
  String get forgotPasswordBackToLogin => 'Terug naar inloggen';

  @override
  String get resetPasswordTitle => 'Nieuw wachtwoord';

  @override
  String get resetPasswordSubtitle =>
      'Voer je nieuwe wachtwoord in en bevestig het.';

  @override
  String get resetPasswordNewLabel => 'Nieuw wachtwoord';

  @override
  String get resetPasswordConfirmLabel => 'Nieuw wachtwoord bevestigen';

  @override
  String get resetPasswordButton => 'Wachtwoord instellen';

  @override
  String get resetPasswordSuccess => 'Wachtwoord succesvol opnieuw ingesteld!';

  @override
  String get onboardingSkip => 'Overslaan';

  @override
  String get onboardingContinue => 'Doorgaan';

  @override
  String get onboardingStart => 'Aan de slag';

  @override
  String get onboardingPage1Title => 'Kansen voor jou';

  @override
  String get onboardingPage1Subtitle =>
      'Bekijk projecten en uitnodigingen die passen bij jouw vaardigheden en beschikbaarheid.';

  @override
  String get onboardingPage2Title => 'Voer uit met duidelijkheid';

  @override
  String get onboardingPage2Subtitle =>
      'Volg fasen, upload bewijs en houd de klant op de hoogte.';

  @override
  String get onboardingPage3Title => 'Veilig betaald worden';

  @override
  String get onboardingPage3Subtitle =>
      'Betalingen via Stripe Connect na goedkeuring van elke fase door de klant.';

  @override
  String get navJobs => 'Jobs';

  @override
  String get navExecution => 'In uitvoering';

  @override
  String get navNotifications => 'Meldingen';

  @override
  String get navPayments => 'Betalingen';

  @override
  String get navTools => 'Gereedschap';

  @override
  String get navProfile => 'Profiel';

  @override
  String get toolsTitle => 'Gereedschap';

  @override
  String get toolsTabAll => 'Alles';

  @override
  String get toolsAvailable => 'Beschikbaar';

  @override
  String get toolsInUse => 'In gebruik';

  @override
  String toolsInUseBy(String name) {
    return 'In gebruik bij $name';
  }

  @override
  String get toolsYouHave => 'Bij jou';

  @override
  String get toolsLoadError => 'Gereedschap laden mislukt';

  @override
  String get toolsEmpty => 'Geen gereedschap in deze categorie';

  @override
  String get toolsEmptySubtitle =>
      'Gereedschap verschijnt hier wanneer het beschikbaar is om op te halen';

  @override
  String get toolsRequest => 'Aanvragen';

  @override
  String get toolsReturn => 'Terugbrengen';

  @override
  String get toolsUnavailable => 'Niet beschikbaar';

  @override
  String get toolsCategory => 'Categorie';

  @override
  String get toolsDetailTitle => 'Gereedschap';

  @override
  String get toolsSearchHint => 'Gereedschap zoeken';

  @override
  String get toolsBadgeAwaitingAdmin => 'Wacht op beheerder';

  @override
  String toolsPendingHandoff(String name) {
    return 'Inlevering in behandeling · $name';
  }

  @override
  String get toolsRequestReturn => 'Inlevering aanvragen';

  @override
  String get toolsAdminConfirmsReturnBody =>
      'Een beheerder bevestigt wanneer het gereedschap weer in de stalling is.';

  @override
  String get toolsReturnAlreadyPendingTitle => 'Aanvraag al verstuurd';

  @override
  String get toolsReturnAlreadyPendingBody =>
      'Wacht tot een beheerder de ontvangst bevestigt.';

  @override
  String get toolsReturnRequestRecorded => 'Inleververzoek geregistreerd';

  @override
  String get toolsEmptySearch => 'Geen gereedschap gevonden';

  @override
  String get pushChannelName => 'OX Meldingen';

  @override
  String get pushChannelDescription => 'Meldingen van OX Field Services';

  @override
  String get workerStatusAvailable => 'Beschikbaar';

  @override
  String get workerStatusUnavailable => 'Niet beschikbaar';

  @override
  String workerRating(String rating) {
    return 'Beoordeling: $rating';
  }

  @override
  String get defaultWorkerName => 'Werknemer';

  @override
  String get jobsActiveSection => 'MIJN ACTIEVE JOBS';

  @override
  String get jobsAvailableSection => 'BESCHIKBARE JOBS VOOR JOU';

  @override
  String get jobsNoActive => 'Je opdrachten verschijnen hier';

  @override
  String get jobsNoActiveSubtitle =>
      'Zodra je toegewezen projecten hebt, staan ze in deze lijst.';

  @override
  String get jobsNoAvailable => 'Je werk verschijnt hier';

  @override
  String get jobsNoAvailableSubtitle =>
      'Nieuwe passende opdrachten voor jouw profiel verschijnen hier zodra ze beschikbaar zijn.';

  @override
  String get jobsLoadError => 'Fout bij laden van jobs';

  @override
  String get jobCompatibility => 'Match: ';

  @override
  String get jobContinueExecution => 'Uitvoering voortzetten';

  @override
  String get jobViewDetails => 'Details bekijken';

  @override
  String phaseOrderLabel(int order) {
    return 'Fase $order';
  }

  @override
  String phaseOrderAndName(int order, String name) {
    return 'Fase $order — $name';
  }

  @override
  String get jobDetailTitle => 'Jobdetails';

  @override
  String get jobInfoSection => 'INFORMATIE';

  @override
  String get jobPhasesPaymentsSection => 'FASEN & BETALINGEN';

  @override
  String get jobInfoDeadline => 'Deadline';

  @override
  String get jobInfoLocation => 'Locatie';

  @override
  String get jobInfoDescription => 'Beschrijving';

  @override
  String get jobTotal => 'Totaal';

  @override
  String get jobTimelineSection => 'ACTIVITEIT';

  @override
  String get jobTimelineLoadMore => 'Meer laden';

  @override
  String get jobTimelineEmpty => 'Nog geen activiteit.';

  @override
  String get jobTimelineFilter => 'Filter';

  @override
  String get jobTimelineFilterTitle => 'Gebeurtenistypen';

  @override
  String get jobTimelineFilterHint => 'Laat alles uit om elk type te tonen.';

  @override
  String get jobTimelineApply => 'Toepassen';

  @override
  String jobTimelinePaymentAmount(String amount) {
    return '€ $amount';
  }

  @override
  String get jobTimelineTypeEvidenceUploaded => 'Bewijs geüpload';

  @override
  String get jobTimelineTypeWorkerComment => 'Opmerking';

  @override
  String get jobTimelineTypePhaseStarted => 'Fase gestart';

  @override
  String get jobTimelineTypePhaseValidated => 'Fase gevalideerd';

  @override
  String get jobTimelineTypePhaseRejected => 'Fase afgewezen';

  @override
  String get jobTimelineTypePaymentReleased => 'Betaling vrijgegeven';

  @override
  String get jobAcceptedSuccess => 'Job succesvol geaccepteerd!';

  @override
  String get jobsNoContractError =>
      'Geen contract gevonden voor dit project. Wacht op toewijzing door de beheerder.';

  @override
  String get jobAcceptButton => 'Job accepteren';

  @override
  String get jobDeclineButton => 'Weigeren';

  @override
  String get jobAwaitingPaymentMsg =>
      'Contract getekend. Wachten tot de klant de betaling uitvoert om de uitvoering te starten.';

  @override
  String get jobAwaitingStartMsg =>
      'Betaling bevestigd! Het project wordt binnenkort geactiveerd en fasen verschijnen in het tabblad \"In uitvoering\".';

  @override
  String get jobAcceptDialogTitle => 'Job accepteren';

  @override
  String get jobAcceptDialogContent =>
      'Door te accepteren, verbind je je ertoe alle fasen uit te voeren zoals overeengekomen. Wil je doorgaan?';

  @override
  String get dialogAccept => 'Accepteren';

  @override
  String get statusInExecution => 'In uitvoering';

  @override
  String get statusActiveEscrow => 'Actieve escrow';

  @override
  String get statusContractSigned => 'Contract getekend';

  @override
  String get executionTitle => 'In uitvoering';

  @override
  String executionYourPhases(int count) {
    return 'JOUW FASEN ($count)';
  }

  @override
  String executionFullProjectPhases(int count) {
    return 'Volledig project: $count fasen';
  }

  @override
  String get executionViewAllPhases => 'Alle fasen bekijken';

  @override
  String get jobRoleLeadWorker => 'Hoofduitvoerder';

  @override
  String get jobRoleFieldWorker => 'Vakmedewerker';

  @override
  String get jobRoleSupervisor => 'Supervisor';

  @override
  String get jobMyRoleSection => 'JOUW ROL';

  @override
  String jobTeamSizeLabel(int count) {
    return 'Team: $count medewerkers op dit project';
  }

  @override
  String get jobsEmptyAssignedTitle =>
      'Je hebt momenteel geen toegewezen projecten.';

  @override
  String get jobsEmptyAssignedSubtitle =>
      'Neem contact op met de beheerder om aan een project te worden toegewezen.';

  @override
  String get executionNoPhases => 'Nog geen werk';

  @override
  String get executionNoPhasesSubtitle => 'Als er fases lopen, zie je ze hier.';

  @override
  String executionLoadError(String error) {
    return 'Fout bij laden van fasen: $error';
  }

  @override
  String get phaseExecutionTitle => 'Fase-uitvoering';

  @override
  String get phaseChecklist => 'FASE-CHECKLIST';

  @override
  String get phaseChecklistItemMaterials => 'Materialen voorbereid';

  @override
  String get phaseChecklistItemPpe => 'PBM gebruikt';

  @override
  String get phaseChecklistItemWorkStarted => 'Werk gestart';

  @override
  String get phaseChecklistItemSafety => 'Veiligheidscheck';

  @override
  String get phaseChecklistItemPhotoDoc => 'Fotodocumentatie';

  @override
  String get phaseEvidences => 'BEWIJSMATERIAAL';

  @override
  String phaseEvidenceCount(int images, int videos) {
    return '$images foto(\'s) • $videos video(\'s)';
  }

  @override
  String phaseAmountLabel(String amount) {
    return '€ $amount in deze fase';
  }

  @override
  String get phaseReadyMsg =>
      'Klaar om te beginnen? Start de fase om het uploaden van bewijsmateriaal te ontgrendelen.';

  @override
  String get phaseStartButton => 'Fase starten';

  @override
  String get phaseErrorNotFound => 'Fase niet gevonden.';

  @override
  String get phaseErrorNeedEvidenceBeforeSubmit =>
      'Upload minstens één bewijs voordat je indient voor beoordeling.';

  @override
  String get phaseAddMedia => 'Foto / video toevoegen';

  @override
  String get phaseSubmitButton => 'Fase als voltooid markeren';

  @override
  String get phaseAddMinPhotos =>
      'Voeg minimaal 3 foto\'s/video\'s toe om in te dienen';

  @override
  String get phaseAddRequiredMedia =>
      'Je moet 1 foto en 1 video uploaden (30s tot 1m30s).';

  @override
  String get phaseUploadQueueing => 'Offline upload voorbereiden';

  @override
  String get phaseUploadPhoto => 'Foto uploaden';

  @override
  String get phaseUploadVideo => 'Video uploaden';

  @override
  String get phaseUploadFinishing => 'Upload afronden';

  @override
  String get phaseOutboxSyncing => 'Bewijs synchroniseren...';

  @override
  String get phaseOutboxFailed =>
      'Synchronisatie van bewijs mislukt. Probeer opnieuw.';

  @override
  String get phaseOutboxPending =>
      'Bewijs offline opgeslagen en wacht op synchronisatie.';

  @override
  String get phaseOutboxSendNow => 'Nu verzenden';

  @override
  String get phaseReworkRequested => 'Herstelwerk gevraagd';

  @override
  String get phaseReworkHint =>
      'Voeg nieuw bewijs toe en stuur opnieuw in voor beoordeling.';

  @override
  String get phaseAiChecklistTitle => 'AI-CHECKLIST VAN DE FASE';

  @override
  String get phaseAiChecklistRequiresPhoto => 'foto aanbevolen';

  @override
  String get phaseAiWalkthroughButton => 'AI-walkthrough van de fase';

  @override
  String get phaseAiWalkthroughProcessing =>
      'Verwerken met AI... dit kan enkele seconden duren';

  @override
  String get phaseAiWalkthroughError =>
      'AI-walkthrough kon niet worden verwerkt. Ga normaal verder met de fase.';

  @override
  String get phaseAiWalkthroughEmpty => 'AI gaf deze keer geen items terug.';

  @override
  String get phaseAiWalkthroughSheetTitle => 'Door AI gegenereerde checklist';

  @override
  String get phaseAiWalkthroughRequiresPhoto =>
      'Aanbevolen om met foto vast te leggen';

  @override
  String get phaseAiWalkthroughDiscard => 'Verwerpen';

  @override
  String get phaseAiWalkthroughSaved =>
      'AI-checklist voorbereid voor deze fase.';

  @override
  String get phaseAiWalkthroughSave => 'Checklist opslaan';

  @override
  String get phaseAwaitingReview =>
      'Wachten tot de klant de fase beoordeelt en valideert.';

  @override
  String get phaseSubmittedSuccess => 'Fase gemarkeerd als voltooid!';

  @override
  String get phaseStartedSuccess =>
      'Fase gestart! Je kunt nu bewijsmateriaal uploaden.';

  @override
  String get phaseSubmitDialogTitle => 'Fase voltooien';

  @override
  String get phaseSubmitDialogContent =>
      'Het bewijs is zichtbaar voor de klant. De projectmanager vraagt de betaling aan.';

  @override
  String get dialogSend => 'Indienen';

  @override
  String get phaseNoActiveTitle => 'Geen fasen in uitvoering';

  @override
  String get phaseNoActiveSubtitle =>
      'Accepteer een beschikbare job om je fasen uit te voeren.';

  @override
  String get phaseStatusInProgress => 'In uitvoering';

  @override
  String get phaseStatusUnderReview => 'In beoordeling';

  @override
  String get phaseStatusEvidenceUploaded => 'Bewijs geüpload';

  @override
  String get phaseStatusValidated => 'Afgerond';

  @override
  String get phaseStatusRejected => 'Afgewezen';

  @override
  String get phaseStatusPending => 'In behandeling';

  @override
  String get phaseStatusAwaitingStart => 'Wachten op start';

  @override
  String uploadTitle(int count) {
    return 'Bewijsmateriaal ($count/2)';
  }

  @override
  String get uploadNoPhoto => 'Geen foto geselecteerd';

  @override
  String get uploadMinPhotos => 'Minimaal 3 foto\'s om de fase in te dienen';

  @override
  String get uploadNoMediaSelected => 'Geen bewijs geselecteerd';

  @override
  String get uploadNeedPhotoAndVideo =>
      'Verplicht: 1 foto en 1 video tussen 30s en 1m30s';

  @override
  String get uploadSelectedPhoto => 'Geselecteerde foto';

  @override
  String get uploadSelectedVideo => 'Geselecteerde video';

  @override
  String uploadSelectedVideoWithDuration(String duration) {
    return 'Geselecteerde video ($duration)';
  }

  @override
  String get uploadRecordVideo => 'Video opnemen';

  @override
  String get uploadVideoFromGallery => 'Video uit galerij';

  @override
  String get uploadConfirmRequired => 'Foto en video uploaden';

  @override
  String get uploadVideoDurationInvalid =>
      'Video moet tussen 30s en 1m30s zijn.';

  @override
  String get uploadTakePhoto => 'Foto maken';

  @override
  String get uploadFromGallery => 'Uit galerij';

  @override
  String uploadConfirmButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bevestigen ($count bestanden)',
      one: 'Bevestigen (1 bestand)',
    );
    return '$_temp0';
  }

  @override
  String get uploadUploading => 'Uploaden...';

  @override
  String get uploadSuccess => 'Bewijsmateriaal succesvol geüpload!';

  @override
  String uploadError(String error) {
    return 'Uploadfout: $error';
  }

  @override
  String get evidenceAiCaptionTitle => 'AI-bijschrift';

  @override
  String get evidenceAiCaptionLoading => 'Bijschrift genereren...';

  @override
  String get evidenceAiCaptionUnavailable => 'Bijschrift niet beschikbaar';

  @override
  String get evidenceAiCaptionGenerate => 'Genereren met AI';

  @override
  String get evidenceAiCaptionGenerateError =>
      'AI-bijschrift kon niet worden gegenereerd.';

  @override
  String get evidenceAiCaptionEditTitle => 'Bijschrift bewerken';

  @override
  String get evidenceAiCaptionEditHint => 'Beschrijf het bewijs kort';

  @override
  String get voiceRecorderMicPermissionRequired =>
      'Microfoontoestemming is vereist om op te nemen.';

  @override
  String get voiceRecorderMicUnavailable => 'Microfoon niet beschikbaar.';

  @override
  String get voiceRecorderTitle => 'Audiocommentaar';

  @override
  String get voiceRecorderHint =>
      'Neem een kort bericht op. Het wordt samen met het commentaar verzonden.';

  @override
  String get voiceRecorderStopAndSend => 'Stoppen en verzenden';

  @override
  String get voiceRecorderStartRecording => 'Opname starten';

  @override
  String get notificationsTitle => 'Meldingen';

  @override
  String get notificationsMarkAllRead => 'Alles als gelezen markeren';

  @override
  String get notificationsEmpty => 'Geen meldingen';

  @override
  String get notificationsLoadError => 'Fout bij laden';

  @override
  String notificationsLoadErrorWithDetail(String error) {
    return 'Fout bij laden: $error';
  }

  @override
  String get paymentsTitle => 'Mijn betalingen';

  @override
  String get paymentsTotalReceived => 'TOTAAL ONTVANGEN';

  @override
  String get paymentsReleasedLabel =>
      'Directe afspraak met opdrachtgever (buiten OX)';

  @override
  String get paymentsLoadError => 'Fout bij laden van betalingen';

  @override
  String get paymentsEmpty => 'Nog geen betalingen';

  @override
  String get paymentsEmptySubtitle =>
      'Betalingen voor het werk worden rechtstreeks met de opdrachtgever afgesproken.';

  @override
  String get paymentsConnectSetupMessage =>
      'Stel je account in om uitbetalingen te ontvangen. Zelfde beveiligde Stripe-flow als in je profiel.';

  @override
  String get paymentStatusReleased => 'Vrijgegeven';

  @override
  String paymentStatusReleasedOn(String date) {
    return 'Vrijgegeven op $date';
  }

  @override
  String get paymentStatusPending => 'Wachten op vrijgave';

  @override
  String get paymentDefaultTitle => 'Betaling';

  @override
  String get profileTitle => 'Mijn profiel';

  @override
  String get profileLogoutTitle => 'Uitloggen';

  @override
  String get profileLogoutConfirm => 'Wil je uitloggen?';

  @override
  String get profileStatusSection => 'STATUS';

  @override
  String get profileSkillsSection => 'VAARDIGHEDEN';

  @override
  String get profileAvailabilityLabel => 'Beschikbaarheid';

  @override
  String get profileShelterLabel => 'Shelter-certificering';

  @override
  String get profileCertifiedValue => 'Gecertificeerd';

  @override
  String get profileNotCertifiedValue => 'Niet gecertificeerd';

  @override
  String get profileSkillsHint => 'Tik op vaardigheden om ze te selecteren';

  @override
  String get profileMarkUnavailable => 'Markeren als niet beschikbaar';

  @override
  String get profileMarkAvailable => 'Markeren als beschikbaar';

  @override
  String profileSignoutError(String error) {
    return 'Uitlogfout: $error';
  }

  @override
  String get profilePhotoTitle => 'Profielfoto';

  @override
  String get profilePhotoChangeHint => 'Tik om te wijzigen';

  @override
  String get profilePhotoGallery => 'Galerij';

  @override
  String get profilePhotoCamera => 'Camera';

  @override
  String get profilePhotoRemove => 'Foto verwijderen';

  @override
  String get profilePhotoPromptTitle => 'Voeg een profielfoto toe';

  @override
  String get profilePhotoPromptBody =>
      'Zo personaliseer je je account. Je kunt dit later in je profiel wijzigen.';

  @override
  String get profilePhotoPromptLater => 'Nu niet';

  @override
  String get profilePhotoUploadError =>
      'Foto uploaden mislukt. Probeer opnieuw.';

  @override
  String get profilePhotoSizeError => 'Afbeelding is te groot (max. 5 MB).';

  @override
  String get profilePhotoTypeError => 'Gebruik JPEG of PNG.';

  @override
  String get profilePhotoRemoveMessage =>
      'De foto wordt van je account verwijderd.';

  @override
  String get bankSection => 'BETAALREKENING';

  @override
  String get bankNotStartedDesc =>
      'Tik op Nu instellen om je Connect-account aan te maken en bankgegevens in het beveiligde Stripe-formulier in te vullen.';

  @override
  String get bankConfigureButton => 'Nu instellen';

  @override
  String get bankPendingDesc =>
      'Je account is aangemaakt, maar er is nog wat informatie nodig om te beginnen met ontvangen:';

  @override
  String get bankContinueButton => 'Registratie voortzetten';

  @override
  String get bankActivePaymentInfo =>
      'Betalingen worden binnen 2 werkdagen gestort nadat elke fase door de klant is gevalideerd.';

  @override
  String get bankUpdateButton => 'Bankgegevens bijwerken';

  @override
  String get bankRestrictedDefault =>
      'Er zijn openstaande problemen die je uitbetalingen blokkeren.';

  @override
  String get bankResolveButton => 'Problemen oplossen';

  @override
  String get bankStatusActive => 'Actief';

  @override
  String get bankStatusPending => 'In behandeling';

  @override
  String get bankStatusRestricted => 'Geblokkeerd';

  @override
  String get bankStatusNotConfigured => 'Niet geconfigureerd';

  @override
  String get bankAccountDefault => 'Bankrekening';

  @override
  String get bankOnboardingError => 'Kon de onboarding-link niet openen';

  @override
  String get bankRetryButton => 'Opnieuw proberen';

  @override
  String bankStatusError(String error) {
    return 'Fout bij controleren status: $error';
  }

  @override
  String get bankReqFullName => 'Volledige naam';

  @override
  String get bankReqBirthDate => 'Geboortedatum';

  @override
  String get bankReqIdDocument => 'Identiteitsbewijs';

  @override
  String get bankReqAddress => 'Thuisadres';

  @override
  String get bankReqBankData => 'Bankgegevens (IBAN of rekening)';

  @override
  String get bankReqStripeTerms => 'Stripe-voorwaarden accepteren';

  @override
  String get bankReqProfile => 'Professioneel profiel';

  @override
  String get bankStripeDisabledPastDue =>
      'Er ontbreekt informatie of data is verlopen. Rond je gegevens in Stripe af om weer uitbetaald te worden.';

  @override
  String get bankStripeDisabledPendingVerification =>
      'Stripe controleert je gegevens. Kom later terug of vul aan wat ze vragen.';

  @override
  String get bankStripeDisabledUnderReview =>
      'Je account wordt beoordeeld. Wacht of vul aan als Stripe dat vraagt.';

  @override
  String get bankStripeDisabledRejected =>
      'Stripe heeft deze betaalrekening niet geaccepteerd. Neem contact op met OX-support.';

  @override
  String get bankReqProductDescription =>
      'Omschrijving van je activiteit of diensten';

  @override
  String get bankReqBusinessType => 'Type bedrijf (zzp of rechtspersoon)';

  @override
  String get bankReqRepresentativeDetails =>
      'Gegevens wettelijk vertegenwoordiger';

  @override
  String get bankReqRepresentativeAddress => 'Adres van de vertegenwoordiger';

  @override
  String get bankReqCompanyInfo => 'Bedrijfsgegevens';

  @override
  String get bankReqContactEmailPhone => 'E-mail of telefoon voor contact';

  @override
  String get bankReqWebsiteOrSocial => 'Website of online aanwezigheid';

  @override
  String get bankReqAdditionalVerification =>
      'Extra document of verificatie door Stripe';

  @override
  String get bankReqFallbackStripeForm =>
      'Ontbrekende gegevens — vul ze in het beveiligde Stripe-formulier in';

  @override
  String get bankConnectBrowserHint =>
      'Opent Stripe in de browser. Kom daarna terug naar deze app om de status te verversen.';

  @override
  String get stripeConnectBannerMessage =>
      'Betaalaccount onvolledig. Voltooi in je profiel om overschrijvingen te ontvangen.';

  @override
  String get stripeConnectBannerCta => 'Naar profiel';

  @override
  String get notifUserWelcomeTitle => 'Welkom bij OX Field Service';

  @override
  String get notifUserWelcomeBody => 'Je account is succesvol aangemaakt.';

  @override
  String get notifWorkerInvitedTitle => 'Projectuitnodiging';

  @override
  String notifWorkerInvitedBody(String projectTitle) {
    return 'Je bent geselecteerd voor het project \"$projectTitle\".';
  }

  @override
  String get notifWorkerAssignedTitle => 'Toewijzing bevestigd';

  @override
  String notifWorkerAssignedBody(String projectTitle) {
    return 'Je bent toegewezen aan het project \"$projectTitle\".';
  }

  @override
  String get notifContractCreatedTitle => 'Nieuw contract';

  @override
  String notifContractCreatedBody(String projectTitle) {
    return 'Je bent toegewezen aan het project \"$projectTitle\". Onderteken het contract om door te gaan.';
  }

  @override
  String get notifContractSignedWorkerTitle => 'Contract getekend';

  @override
  String notifContractSignedWorkerBody(String projectTitle) {
    return 'Je hebt het contract voor project \"$projectTitle\" getekend.';
  }

  @override
  String get notifEscrowHeldTitle => 'Betaling in escrow';

  @override
  String notifEscrowHeldBody(String projectTitle) {
    return 'De waarde van project \"$projectTitle\" is in escrow gehouden.';
  }

  @override
  String get notifProjectActivatedTitle => 'Project actief';

  @override
  String notifProjectActivatedBody(String projectTitle) {
    return 'Het project \"$projectTitle\" is bezig.';
  }

  @override
  String get notifPhaseStartedTitle => 'Fase gestart';

  @override
  String notifPhaseStartedBody(String phaseName, String projectTitle) {
    return 'Fase \"$phaseName\" van project \"$projectTitle\" is gestart.';
  }

  @override
  String get notifPhaseValidatedWorkerTitle => 'Fase goedgekeurd';

  @override
  String notifPhaseValidatedWorkerBody(String phaseName, String projectTitle) {
    return 'Je fase \"$phaseName\" is goedgekeurd in \"$projectTitle\".';
  }

  @override
  String get notifPhaseRejectedWorkerTitle => 'Fase afgewezen';

  @override
  String notifPhaseRejectedWorkerBody(String phaseName, String projectTitle) {
    return 'Fase \"$phaseName\" van \"$projectTitle\" is afgewezen en heeft aanpassingen nodig.';
  }

  @override
  String get notifPaymentTransferredWorkerTitle => 'Overboeking ontvangen';

  @override
  String notifPaymentTransferredWorkerBody(String amount, String projectTitle) {
    return '€ $amount is bijgeschreven voor project \"$projectTitle\".';
  }

  @override
  String get notifEscrowReleasedWorkerTitle => 'Betaling vrijgegeven';

  @override
  String notifEscrowReleasedWorkerBody(String projectTitle) {
    return 'De betaling voor project \"$projectTitle\" is vrijgegeven.';
  }

  @override
  String get notifProjectClosedTitle => 'Project afgesloten';

  @override
  String notifProjectClosedBody(String projectTitle) {
    return 'Het project \"$projectTitle\" is afgesloten.';
  }

  @override
  String get notifWorkerRatedTitle => 'Nieuwe beoordeling';

  @override
  String notifWorkerRatedBody(String score, String projectTitle) {
    return 'Je hebt een beoordeling van $score ontvangen voor project \"$projectTitle\".';
  }

  @override
  String get notifProjectCreatedClientTitle => 'Project aangemaakt';

  @override
  String notifProjectCreatedClientBody(String projectTitle) {
    return 'Het project \"$projectTitle\" is aangemaakt.';
  }

  @override
  String get notifProjectCreatedAdminTitle => 'Nieuw project';

  @override
  String notifProjectCreatedAdminBody(String projectTitle) {
    return 'De klant heeft het project \"$projectTitle\" aangemaakt.';
  }

  @override
  String get notifProjectInValidationTitle => 'Project in validatie';

  @override
  String notifProjectInValidationBody(String projectTitle) {
    return '\"$projectTitle\" is ter validatie verstuurd.';
  }

  @override
  String get notifProjectMatchedTitle => 'Project in uitvoering';

  @override
  String notifProjectMatchedBody(String projectTitle) {
    return '$projectTitle is in uitvoering en wacht op executie.';
  }

  @override
  String get notifProjectClosingTitle => 'Project wordt afgesloten';

  @override
  String notifProjectClosingBody(String projectTitle) {
    return 'Alle fases van \"$projectTitle\" zijn gevalideerd. Afsluiting is bezig.';
  }

  @override
  String get notifProjectRejectedTitle => 'Project afgewezen';

  @override
  String notifProjectRejectedBody(String projectTitle) {
    return 'Het project \"$projectTitle\" is afgewezen.';
  }

  @override
  String get notifProjectUpdatedGenericTitle => 'Project bijgewerkt';

  @override
  String notifProjectUpdatedGenericBody(String projectTitle) {
    return 'De status van project \"$projectTitle\" is gewijzigd.';
  }

  @override
  String get notifPhaseEvidenceUploadedClientTitle => 'Nieuwe updates';

  @override
  String notifPhaseEvidenceUploadedClientBody(
      String workerName, String phaseName, String projectTitle) {
    return '$workerName stuurde updates naar $phaseName.';
  }

  @override
  String get notifPhaseEvidenceUploadedAdminTitle => 'Nieuwe updates';

  @override
  String notifPhaseEvidenceUploadedAdminBody(
      String workerName, String projectTitle, String phaseName) {
    return '$workerName stuurde updates naar $phaseName.';
  }

  @override
  String get notifPhaseUnderReviewClientTitle => 'Fase in beoordeling';

  @override
  String notifPhaseUnderReviewClientBody(
      String phaseName, String projectTitle) {
    return 'Fase \"$phaseName\" van \"$projectTitle\" wacht op jouw validatie.';
  }

  @override
  String get notifPhaseValidatedClientTitle => 'Fase gevalideerd';

  @override
  String notifPhaseValidatedClientBody(String phaseName, String projectTitle) {
    return 'Fase \"$phaseName\" van project \"$projectTitle\" is gevalideerd.';
  }

  @override
  String get notifPhaseRejectedClientTitle => 'Afwijzing geregistreerd';

  @override
  String notifPhaseRejectedClientBody(String phaseName, String projectTitle) {
    return 'Fase \"$phaseName\" is als afgewezen gemarkeerd bij project \"$projectTitle\".';
  }

  @override
  String get notifContractSignedClientTitle => 'Contract getekend';

  @override
  String notifContractSignedClientBody(String projectTitle) {
    return 'Het contract voor project \"$projectTitle\" is door de werknemer getekend.';
  }

  @override
  String get notifContractSignedAdminTitle => 'Contract getekend';

  @override
  String notifContractSignedAdminBody(String projectTitle) {
    return 'Project \"$projectTitle\" — contract getekend.';
  }

  @override
  String get notifEscrowReleasedClientTitle => 'Betaling voltooid';

  @override
  String notifEscrowReleasedClientBody(String projectTitle) {
    return 'De betaling voor project \"$projectTitle\" is succesvol overgemaakt.';
  }

  @override
  String get notifPaymentTransferredAdminTitle => 'Betaling overgemaakt';

  @override
  String notifPaymentTransferredAdminBody(String projectTitle) {
    return 'Project \"$projectTitle\" — overschrijving naar werknemer geregistreerd.';
  }

  @override
  String get notifPaymentFailedTitle => 'Betaling mislukt';

  @override
  String notifPaymentFailedBody(String projectTitle) {
    return 'Betaling voor project \"$projectTitle\" kon niet worden voltooid.';
  }

  @override
  String get notifPaymentFailedAdminTitle => 'Betaling mislukt';

  @override
  String notifPaymentFailedAdminBody(String projectTitle) {
    return 'Project \"$projectTitle\" — betaling mislukt.';
  }

  @override
  String get offlineBanner => 'Offline modus';

  @override
  String pendingActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wachtende acties',
      one: '1 wachtende actie',
    );
    return '$_temp0';
  }

  @override
  String failedActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mislukte acties',
      one: '1 mislukte actie',
    );
    return '$_temp0';
  }

  @override
  String staleDataAt(String time) {
    return 'Offline cache van $time';
  }

  @override
  String get outboxTrayTitle => 'Synchronisatie';

  @override
  String get outboxRetry => 'Nu opnieuw proberen';

  @override
  String get outboxDiscard => 'Verwijderen';

  @override
  String get outboxFailedPermanent => 'Permanente fout';

  @override
  String get actionEnqueuedOffline => 'Actie in wachtrij gezet';

  @override
  String get navProjects => 'Projecten';

  @override
  String get commonClear => 'Wissen';

  @override
  String get commonSeeAll => 'Alles bekijken';

  @override
  String get loginWelcomeBack => 'Welkom terug';

  @override
  String get registerSubtitle => 'Maak je werknemersaccount aan';

  @override
  String get languageSelectorTitle => 'Taal';

  @override
  String get homeGreetingMorning => 'Goedemorgen';

  @override
  String get homeGreetingAfternoon => 'Goedemiddag';

  @override
  String get homeGreetingEvening => 'Goedenavond';

  @override
  String get homeHeaderSubtitle => 'Bekijk je projecten van vandaag';

  @override
  String get homeQuickActionMyProjects => 'Mijn Projecten';

  @override
  String get homeQuickActionMap => 'Kaart';

  @override
  String get workerMapTitle => 'Projectkaart';

  @override
  String get workerMapEmpty =>
      'Geen projecten met een adres om op de kaart te tonen.';

  @override
  String workerMapGeocodeWarning(int count) {
    return '$count projecten konden niet op de kaart worden gezet.';
  }

  @override
  String get workerMapLocationPermissionDenied =>
      'Locatietoestemming is nodig om de kaart op uw positie te centreren.';

  @override
  String get homeRecentActivity => 'Recente activiteit';

  @override
  String get homeNoRecentActivity => 'Geen recente activiteit';

  @override
  String get homeNoRecentPhotos => 'Nog geen recente foto\'s in je projecten.';

  @override
  String homeActivityDaysShort(int days) {
    return '${days}d';
  }

  @override
  String get homeMyWork => 'Mijn werk';

  @override
  String get homeFilterRecent => 'Recent';

  @override
  String get homeFilterActive => 'Actief';

  @override
  String get homeFilterFavorites => 'Fases';

  @override
  String get homeDateFilterAll => 'Alle dagen';

  @override
  String get homeDateFilterToday => 'Vandaag';

  @override
  String get homeDateFilterTomorrow => 'Morgen';

  @override
  String get homeDateFilterPhaseless => 'Geen Fases';

  @override
  String get homeOpenExecution => 'Uitvoering openen';

  @override
  String get homeNoPhaselessProjects => 'Geen projecten zonder fases';

  @override
  String get homeNoPhaselessProjectsSubtitle =>
      'Al uw projecten hebben geconfigureerde fasen';

  @override
  String get homeNoAssignedProjectTitle => 'Nog geen project toegewezen';

  @override
  String get homeNoAssignedProjectSubtitle =>
      'Wanneer een project wordt toegewezen, verschijnt het hier.';

  @override
  String get homeNoProjectFound => 'Geen projecten gevonden';

  @override
  String get homeNoProjectFoundSubtitle =>
      'Projecten die aan jou zijn toegewezen verschijnen hier';

  @override
  String get homeSeeAll => 'Alles bekijken';

  @override
  String get homeTeamSectionTitle => 'Mijn ploeg';

  @override
  String get homeTeamMembersLabel => 'Leden';

  @override
  String get homeTeamProjectsLabel => 'Projecten';

  @override
  String get homeTeamEmpty =>
      'Je zit nog niet in een ploeg of deelt nog geen project met collega\'s.';

  @override
  String get homeTeamYou => 'Jij';

  @override
  String get homeTeamNoSharedProjects =>
      'Nog geen projecten gekoppeld aan dit team.';

  @override
  String get homeProjectPeersTitle => 'Collega\'s op je projecten';

  @override
  String get homeCrewGroupsTitle => 'Teams (crew)';

  @override
  String get projectsTitle => 'Projecten';

  @override
  String get projectsSearchHint => 'Projecten zoeken...';

  @override
  String get projectsFilterAll => 'Alle';

  @override
  String get projectsFilterActive => 'Actief';

  @override
  String get projectsFilterCompleted => 'Voltooid';

  @override
  String get projectsUnavailableTitle => 'Nu geen projecten beschikbaar';

  @override
  String get projectsUnavailableSubtitle =>
      'Wanneer er projecten voor jou zijn, verschijnen ze hier.';

  @override
  String get projectsLoadFailedTitle => 'Projecten konden niet worden geladen';

  @override
  String get projectsEmptyTitle => 'Geen projecten';

  @override
  String get projectsEmptySubtitle =>
      'Je toegewezen projecten verschijnen hier';

  @override
  String projectsNoResults(String query) {
    return 'Geen resultaten voor \"$query\"';
  }

  @override
  String get projectsStatusSign => 'Ondertekenen';

  @override
  String get projectsStatusActive => 'Actief';

  @override
  String get projectsRoleLead => 'Leider';

  @override
  String get projectsRoleField => 'Veld';

  @override
  String get projectsTeamLabel => 'Team';

  @override
  String projectsPhasesProgress(int done, int total) {
    return '$done/$total fasen';
  }

  @override
  String get projectStatusAwaiting => 'In afwachting';

  @override
  String get projectStatusClosing => 'Afsluiten';

  @override
  String get projectStatusClosed => 'Gesloten';

  @override
  String get cameraTitle => 'Camera';

  @override
  String get cameraChooseModeHint =>
      'Kies hieronder een modus om de camera te openen';

  @override
  String get cameraVideoMode => 'Video';

  @override
  String cameraCaptureError(String error) {
    return 'Fout bij vastleggen: $error';
  }

  @override
  String get cameraNoActivePhase =>
      'Geen actieve fase gevonden. Open eerst een project.';

  @override
  String get cameraNoActivePhaseShort => 'Geen actieve fase';

  @override
  String cameraAddedToPhase(String phaseName) {
    return 'Toegevoegd aan fase \"$phaseName\"';
  }

  @override
  String get cameraPreviewTitle => 'Voorbeeld';

  @override
  String get cameraCapturedVideo => 'Video vastgelegd';

  @override
  String get cameraAiCaptionHint =>
      'AI-bijschrift wordt automatisch gegenereerd na verzending voor beoordeling.';

  @override
  String get cameraPhaseLoading => 'Fase laden…';

  @override
  String get cameraTargetPhaseLabel => 'Verzenden naar fase';

  @override
  String get phaseStartingAutomatically => 'Fase automatisch starten…';

  @override
  String cameraActivePhase(String phaseName) {
    return 'Actieve fase: $phaseName';
  }

  @override
  String get cameraDiscard => 'Verwerpen';

  @override
  String get cameraAddToPhase => 'Aan fase toevoegen';

  @override
  String get evidenceCommentsTitle => 'Bewijs';

  @override
  String get evidenceCommentsSaveError =>
      'Commentaar kon niet worden opgeslagen.';

  @override
  String get evidenceCommentsSendAudioError =>
      'Audio kon niet worden verzonden.';

  @override
  String get evidenceCommentsDeleteError =>
      'Commentaar kon niet worden verwijderd.';

  @override
  String get evidenceCommentsNow => 'nu';

  @override
  String evidenceCommentsMinutesAgo(int minutes) {
    return '$minutes min geleden';
  }

  @override
  String evidenceCommentsHoursAgo(int hours) {
    return '$hours u geleden';
  }

  @override
  String evidenceCommentsLoadError(String error) {
    return 'Fout bij laden van commentaren: $error';
  }

  @override
  String evidenceCommentsCount(int count) {
    return 'Commentaren ($count)';
  }

  @override
  String get evidenceCommentsEmpty => 'Nog geen commentaren.';

  @override
  String get evidenceCommentsDeleteAction => 'Commentaar verwijderen';

  @override
  String get evidenceCommentsListenAudio => 'Audio beluisteren';

  @override
  String get evidenceCommentsInputHint => 'Commentaar toevoegen...';

  @override
  String get uploadOpenSettings => 'Instellingen';

  @override
  String get uploadEnableLocationHint =>
      'Schakel locatie in via instellingen om vast te leggen waar de foto is genomen.';

  @override
  String get uploadGpsFetching => 'Locatie ophalen';

  @override
  String get uploadGpsCaptured => 'Locatie vastgelegd';

  @override
  String get uploadGpsUnavailable => 'Geen locatie';

  @override
  String get uploadOfflineSavedHint =>
      'Bij bevestigen wordt bewijs op het toestel opgeslagen en verzonden zodra internet beschikbaar is.';

  @override
  String phaseDraftReady(int photos, int videos) {
    return 'Concept klaar: $photos foto(\'s) en $videos video(\'s).';
  }

  @override
  String get phaseSelectAtLeastPhotoAndVideo =>
      'Selecteer minstens 1 foto en 1 video.';

  @override
  String get phaseAddPhotoOrVideo => 'Foto / Video toevoegen';

  @override
  String phaseLocalQueueSummary(int total, int photos, int videos) {
    return 'Lokale wachtrij: $total bestand(en) • $photos foto(\'s) • $videos video(\'s)';
  }

  @override
  String get phaseSignatureDoneTitle => 'Conclusie ondertekend';

  @override
  String get phaseSignatureTitle => 'Conclusiehandtekening';

  @override
  String get phaseSignatureDoneSubtitle =>
      'Handtekening succesvol geregistreerd.';

  @override
  String get phaseSignaturePendingSubtitle =>
      'Voltooi de checklist om ondertekening vrij te geven.';

  @override
  String get phaseSignConclusionAction => 'Conclusie ondertekenen';

  @override
  String get phaseSignSheetTitle => 'Faseconclusie ondertekenen';

  @override
  String get phaseSignAboveHint => 'Teken hierboven';

  @override
  String get phaseResponsibleRole => 'Rol: Technisch verantwoordelijke';

  @override
  String get phaseEmptySignatureError =>
      'Lege handtekening. Teken om door te gaan.';

  @override
  String get phaseSignatureSavedSuccess =>
      'Handtekening succesvol geregistreerd';

  @override
  String get phaseConfirmSignatureAction => 'Handtekening bevestigen';

  @override
  String get phaseAddContentTitle => 'Inhoud toevoegen';

  @override
  String get phaseAddContentSubtitle =>
      'Kies vastleggen met camera of meerdere bestanden uit de galerij.';

  @override
  String get phaseCaptureMediaAction => 'Vastleggen (foto of video)';

  @override
  String get phaseGalleryMultiSelectAction => 'Galerij (meervoudige selectie)';

  @override
  String phaseQueueUpdated(int total, int photos, int videos) {
    return 'Wachtrij bijgewerkt: +$total bestand(en) ($photos foto(\'s), $videos video(\'s)).';
  }

  @override
  String get cameraSendToProject => 'Naar project verzenden';

  @override
  String cameraSendBatchToProject(int count) {
    return '$count naar project verzenden';
  }

  @override
  String cameraAddBatchToPhase(int count) {
    return '$count aan fase toevoegen';
  }

  @override
  String get cameraAddMore => 'Meer toevoegen';

  @override
  String get cameraDiscardItem => 'Dit item verwijderen';

  @override
  String cameraUploadingProgress(int current, int total) {
    return '$current van $total verzenden…';
  }

  @override
  String cameraBatchPartial(int success, int failed) {
    return '$success verzonden, $failed mislukt';
  }

  @override
  String cameraBatchEnqueued(int count) {
    return '$count items in de wachtrij — upload op de achtergrond';
  }

  @override
  String projectUploadInProgress(int current, int total) {
    return '$current van $total verzenden…';
  }

  @override
  String projectUploadFailed(int count) {
    return '$count mislukt — tik om opnieuw te proberen';
  }

  @override
  String get projectUploadBackground => 'Bestanden op de achtergrond uploaden…';

  @override
  String get projectOverviewTabProject => 'Project';

  @override
  String get projectOverviewSelectPhaseForMedia =>
      'Tik hieronder op een fase — de camera uploadt naar de gekozen fase.';

  @override
  String get projectOverviewPhaseCompletedNoMedia =>
      'Deze fase is al afgerond. Kies een andere fase.';

  @override
  String get projectOverviewPhaseNoMediaStatus =>
      'Kan geen media toevoegen voor deze fase in de huidige status.';

  @override
  String get projectOverviewPhaseInvalid =>
      'Deze fase hoort niet bij dit project.';

  @override
  String projectOverviewMediaSection(int count) {
    return 'Media ($count)';
  }

  @override
  String get projectOverviewMediaEmpty => 'Nog geen media';

  @override
  String get jobTabPhases => 'Fasen';

  @override
  String get jobTabActivity => 'Activiteit';

  @override
  String get jobTabDocs => 'Docs';

  @override
  String get jobNoPhasesRegistered => 'Geen fasen geregistreerd';

  @override
  String get jobProjectPhasesSection => 'PROJECTFASEN';

  @override
  String get jobDocumentsSection => 'DOCUMENTEN';

  @override
  String get jobAddDocument => 'Document toevoegen';

  @override
  String get jobNoDocuments => 'Geen document geüpload';

  @override
  String get jobDocumentUploadedSuccess => 'Document succesvol geüpload';

  @override
  String get jobDocumentTypeContract => 'Contract';

  @override
  String get jobDocumentTypeInspection => 'Inspectie';

  @override
  String get jobDocumentTypeWorkOrder => 'Werkopdracht';

  @override
  String get jobDocumentTypeOther => 'Overig';

  @override
  String get jobDocumentPreviewTitle => 'Voorbeeld';

  @override
  String get nativeCameraNoCameraFound => 'Geen camera gevonden.';

  @override
  String get nativeCameraOpenFailed => 'Camera kon niet worden geopend.';

  @override
  String get nativeCameraInitFailed => 'Initialiseren van camera mislukt.';

  @override
  String get nativeCameraCapturePhotoError => 'Fout bij foto vastleggen.';

  @override
  String get nativeCameraDone => 'Gereed';

  @override
  String get nativeCameraBack => 'Terug';

  @override
  String get timerSectionLabel => 'TIJD OP LOCATIE';

  @override
  String get timerStart => 'Uitvoering starten';

  @override
  String get timerPause => 'Pauzeren';

  @override
  String get timerResume => 'Hervatten';

  @override
  String get timerComplete => 'Fase afronden';

  @override
  String get timerInsideSite => 'Op locatie';

  @override
  String get timerOutsideSite => 'Buiten locatie — gepauzeerd';

  @override
  String get timerLocationUnknown => 'Locatie onbekend';

  @override
  String get timerStatusIdle => 'Klaar om te starten';

  @override
  String get timerStatusRunning => 'Loopt';

  @override
  String get timerStatusPausedManual => 'Handmatig gepauzeerd';

  @override
  String get timerStatusPausedGeofence => 'Gepauzeerd — je verliet de locatie';

  @override
  String get timerStatusClosing => 'Opslaan...';

  @override
  String get timerStatusStarting => 'Starten...';

  @override
  String get timerPermissionRequired =>
      'Geef ALTIJD-locatie om tijd te registreren';

  @override
  String get timerPermissionGrant => 'Toestemming geven';

  @override
  String timerOfflineQueued(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString gebeurtenissen wachten op sync',
      one: '1 gebeurtenis wacht op sync',
    );
    return '$_temp0';
  }

  @override
  String get timerSyncedAllUp => 'Alles gesynchroniseerd';

  @override
  String get timerNoGeofenceConfigured =>
      'Deze locatie heeft geen geofence ingesteld. Vraag de admin.';

  @override
  String get timerAskAdmin => 'Vraag admin';

  @override
  String get timerSegmentsLabel => 'Segmenten';

  @override
  String timerOpenedAt(String time) {
    return 'Gestart om $time';
  }

  @override
  String get timerStopConfirmTitle => 'Fase afronden?';

  @override
  String get timerStopConfirmBody =>
      'De timer wordt gesloten en de fase gaat naar review. Deze actie kan niet ongedaan worden gemaakt.';

  @override
  String get timerStopConfirmAction => 'Fase afronden';

  @override
  String get timerErrorTitle => 'Kon niet starten';

  @override
  String get timerErrorAnotherActive =>
      'Een andere fase is actief. Sluit die eerst af.';

  @override
  String get timerGoToActivePhase => 'Ga naar fase';

  @override
  String get timerErrorLocationUnavailable =>
      'GPS niet beschikbaar. Controleer of locatie aan staat.';

  @override
  String get timerErrorNotAuthenticated => 'Sessie verlopen. Log opnieuw in.';

  @override
  String get timerErrorOutsideGeofence =>
      'Je bevindt je buiten het werkgebied. Kom dichterbij om te starten.';

  @override
  String timerErrorOutsideGeofenceDist(String dist, String max) {
    return 'Je bent $dist m van de werklocatie (max $max m). Kom dichterbij om te starten.';
  }

  @override
  String get timerErrorNotAssigned =>
      'Je bent niet meer toegewezen aan deze fase. Neem contact op met de beheerder.';

  @override
  String get timerErrorPhaseInvalidStatus =>
      'Deze fase kan nu niet worden gestart. Vernieuw de pagina.';

  @override
  String get errorWrongCredentials =>
      'E-mailadres of wachtwoord onjuist. Controleer en probeer opnieuw.';

  @override
  String get errorEmailNotConfirmed =>
      'Bevestig je e-mail voor je inlogt. Controleer je inbox.';
}
