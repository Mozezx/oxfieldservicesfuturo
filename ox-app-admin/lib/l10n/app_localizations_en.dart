// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OX Admin';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navProjects => 'Projects';

  @override
  String get navWorkers => 'Workers';

  @override
  String get navCrews => 'Crews';

  @override
  String get navPayments => 'Payments';

  @override
  String get navSettings => 'Settings';

  @override
  String get loginTitle => 'OX Admin';

  @override
  String get loginSubtitle => 'Access your admin panel';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String errorAdminSessionValidation(Object code) {
    return 'Failed to validate admin session ($code).';
  }

  @override
  String get errorNoAdminPermission =>
      'Your account does not have admin permissions.';

  @override
  String get errorRequiredEmail => 'Enter your email';

  @override
  String get errorInvalidEmail => 'Invalid email';

  @override
  String get errorRequiredPassword => 'Enter your password';

  @override
  String get errorShortPassword => 'Password too short';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get selectLanguage => 'Select app language';

  @override
  String get dashboardSummary => 'Summary';

  @override
  String get dashboardWorkersActive => 'Active workers';

  @override
  String get dashboardPendingPayments => 'Pending payments';

  @override
  String get dashboardUnread => 'Unread';

  @override
  String get dashboardQuickAccess => 'Quick access';

  @override
  String get dashboardNewProject => 'New project';

  @override
  String get dashboardSendNotification => 'Send notification';

  @override
  String get dashboardRecentProjects => 'Recent projects';

  @override
  String errorLoadProjects(Object error) {
    return 'Failed to load projects: $error';
  }

  @override
  String get noRecentProjects => 'No recent projects.';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get search => 'Search';

  @override
  String get projectsSearchHint => 'By title, id or location';

  @override
  String statusLabel(Object status) {
    return 'Status: $status';
  }

  @override
  String get quickActions => 'Quick actions';

  @override
  String get inviteClient => 'Invite client';

  @override
  String get projectTitleFallback => 'Project';

  @override
  String errorLoadProject(Object error) {
    return 'Failed to load project: $error';
  }

  @override
  String get newProject => 'New Project';

  @override
  String get stepClient => 'Client';

  @override
  String get stepProject => 'Project';

  @override
  String get stepPhases => 'Phases';

  @override
  String get stepReview => 'Review';

  @override
  String get clientLabel => 'Client';

  @override
  String get unregistered => 'Unregistered';

  @override
  String get clientName => 'Client name';

  @override
  String get clientPhone => 'Client phone';

  @override
  String clientResolved(Object name, Object kind) {
    return 'Client: $name ($kind)';
  }

  @override
  String get kindNew => 'new';

  @override
  String get kindExisting => 'existing';

  @override
  String get searching => 'Searching...';

  @override
  String get searchClient => 'Search client';

  @override
  String get title => 'Title';

  @override
  String get location => 'Location';

  @override
  String get budget => 'Budget';

  @override
  String get deadline => 'Deadline';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get phaseName => 'Phase name';

  @override
  String get amount => 'Amount';

  @override
  String phasesTotalDiffers(Object phasesTotal, Object budget) {
    return 'Phases total ($phasesTotal) differs from budget ($budget).';
  }

  @override
  String get addPhase => 'Add phase';

  @override
  String get review => 'Review';

  @override
  String get phases => 'Phases';

  @override
  String get createAndSubmit => 'Create and submit';

  @override
  String get disabledSaveDraft => 'Disabled = Save draft';

  @override
  String get creating => 'Creating...';

  @override
  String get createSubmit => 'Create & submit';

  @override
  String get saveDraft => 'Save draft';

  @override
  String errorLookupClient(Object error) {
    return 'Error searching/creating client: $error';
  }

  @override
  String get workersTitle => 'Workers';

  @override
  String get workersSearchHint => 'Name, id or skill';

  @override
  String get all => 'All';

  @override
  String get available => 'Available';

  @override
  String get unavailable => 'Unavailable';

  @override
  String get workerAvailableShort => 'Available';

  @override
  String get workerUnavailableShort => 'Unavailable';

  @override
  String ratingLabel(Object rating) {
    return 'Rating $rating';
  }

  @override
  String errorLoadWorkers(Object error) {
    return 'Failed to load workers: $error';
  }

  @override
  String ratingDetail(Object rating) {
    return 'Rating: $rating';
  }

  @override
  String availabilityDetail(Object value) {
    return 'Availability: $value';
  }

  @override
  String skillsDetail(Object value) {
    return 'Skills: $value';
  }

  @override
  String get noSkills => 'No skills';

  @override
  String errorGeneric(Object error) {
    return 'Error: $error';
  }

  @override
  String get errorOffline =>
      'No internet connection. Check your network and try again.';

  @override
  String get errorTimeout => 'The connection took too long. Please try again.';

  @override
  String get errorServerUnavailable =>
      'Service is temporarily unavailable. Please try again.';

  @override
  String get errorApiFailed =>
      'We could not complete this action right now. Please try again.';

  @override
  String get errorUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorForbidden =>
      'You do not have permission to perform this action.';

  @override
  String get errorNotFound => 'We could not find the requested resource.';

  @override
  String get errorTryAgain => 'Try again';

  @override
  String get paymentsTitle => 'Payments';

  @override
  String get paymentsSearchHint => 'Project or id';

  @override
  String get untitledProject => 'Untitled project';

  @override
  String errorLoadPayments(Object error) {
    return 'Failed to load payments: $error';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String unreadCount(Object count) {
    return 'Unread: $count';
  }

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get markRead => 'Mark read';

  @override
  String errorLoadNotifications(Object error) {
    return 'Failed to load notifications: $error';
  }

  @override
  String get sendNotificationTitle => 'Send Notification';

  @override
  String get byRole => 'By role';

  @override
  String get byUser => 'By user';

  @override
  String get role => 'Role';

  @override
  String get allWorkers => 'All workers';

  @override
  String get allClients => 'All clients';

  @override
  String get allAdmins => 'All admins';

  @override
  String get userEmail => 'User email';

  @override
  String get notificationType => 'Type (NotificationType)';

  @override
  String get messageTitle => 'Title';

  @override
  String get messageBody => 'Message';

  @override
  String get sending => 'Sending...';

  @override
  String get send => 'Send';

  @override
  String matchingTitle(Object projectId) {
    return 'Matching #$projectId';
  }

  @override
  String get assign => 'Assign';

  @override
  String errorLoadMatching(Object error) {
    return 'Failed to load matching: $error';
  }

  @override
  String get toolsTitle => 'Tools';

  @override
  String get noCategory => 'No category';

  @override
  String errorLoadTools(Object error) {
    return 'Failed to load tools: $error';
  }

  @override
  String get newTool => 'New Tool';

  @override
  String editTool(Object id) {
    return 'Edit Tool #$id';
  }

  @override
  String get toolFormDescription =>
      'Form with name, category and image upload.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesDescription => 'Inline CRUD for tool categories.';

  @override
  String get checkoutsTitle => 'Checkouts';

  @override
  String get checkoutsDescription =>
      'Tools currently checked out with workers.';

  @override
  String get skillsTitle => 'Skills';

  @override
  String errorLoadSkills(Object error) {
    return 'Failed to load skills: $error';
  }

  @override
  String get matchingCurrentTeam => 'Current team';

  @override
  String get matchingAddWorker => 'Add worker';

  @override
  String get matchingRemove => 'Remove';

  @override
  String get matchingRoleLead => 'Lead worker';

  @override
  String get matchingRoleField => 'Field worker';

  @override
  String get matchingRoleSupervisor => 'Supervisor';

  @override
  String get matchingChooseRole => 'Role';

  @override
  String get matchingConfirmAssign => 'Confirm';

  @override
  String get matchingTeamLocked =>
      'The team cannot be changed because work has already started on a phase.';

  @override
  String get matchingClosedProject =>
      'This project is closed; assignments cannot be changed.';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get workerVisibilityTitle => 'Project visibility';

  @override
  String get workerVisibilityStandard =>
      'Standard — sees all available projects';

  @override
  String get workerVisibilityRestricted =>
      'Restricted — only assigned projects';

  @override
  String dashboardProjectsNoWorkers(Object count) {
    return '$count active projects have no workers assigned';
  }

  @override
  String workerActiveProjectsCount(Object count) {
    return '$count projects';
  }

  @override
  String get projectsFilterNoWorkers => 'No workers';

  @override
  String get crewsTitle => 'Crews';

  @override
  String get crewsNameLabel => 'Name';

  @override
  String get crewsDescriptionLabel => 'Description (optional)';

  @override
  String get crewsNewTeam => 'New crew';

  @override
  String get crewsDeleteTeam => 'Delete crew';

  @override
  String crewsDeleteConfirm(Object name) {
    return 'Delete crew \"$name\"? This cannot be undone.';
  }

  @override
  String get crewsEmpty => 'No crews yet. Create one to group workers.';

  @override
  String errorLoadCrews(Object error) {
    return 'Failed to load crews: $error';
  }

  @override
  String get crewsMembersSection => 'Members';

  @override
  String get crewsAddMember => 'Add member';

  @override
  String get crewsNoMembers => 'No members in this crew.';

  @override
  String crewsMemberCount(Object count) {
    return '$count members';
  }

  @override
  String get crewsNoWorkersToAdd => 'No workers available to add.';

  @override
  String get matchingTabIndividual => 'Individual worker';

  @override
  String get matchingTabCrew => 'Crew';

  @override
  String get matchingRoleForAll => 'Role for everyone';

  @override
  String matchingCrewAssignResult(int assigned, int dup, int unavail) {
    return 'Assigned: $assigned. Skipped (already on project): $dup. Skipped (unavailable): $unavail.';
  }

  @override
  String get matchingCrewEmptyHint => 'Create crews from the Crews tab.';
}
