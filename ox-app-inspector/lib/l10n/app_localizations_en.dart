// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OX Inspector';

  @override
  String get navHome => 'Home';

  @override
  String get navMap => 'Map';

  @override
  String get navReviews => 'Reviews';

  @override
  String get navNotifications => 'Notifs.';

  @override
  String get navProfile => 'Profile';

  @override
  String get navActivePhases => 'Active';

  @override
  String get languageSelectorTitle => 'Language';

  @override
  String get themeToggleLight => 'Light Theme';

  @override
  String get themeToggleDark => 'Dark Theme';

  @override
  String get loginTitle => 'Sign In';

  @override
  String get loginEmailLabel => 'Email';

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginButton => 'Sign In';

  @override
  String get logoutButton => 'Sign Out';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNoInternet => 'No internet connection.';

  @override
  String get errorNotFound => 'Not found.';

  @override
  String get errorUnauthorized => 'Access denied.';

  @override
  String get errorServerError => 'Server error. Try again later.';

  @override
  String get emptyStateNoReviews => 'No pending reviews.';

  @override
  String get emptyStateNoNotifications => 'No notifications.';

  @override
  String get emptyStateNoActivePhases => 'No phases currently in progress.';

  @override
  String get emptyStateNoMapData => 'No location data available.';

  @override
  String get phaseStatusInProgress => 'In progress';

  @override
  String get phaseStatusCompleted => 'Completed';

  @override
  String get phaseStatusPending => 'Pending';

  @override
  String get activePhasesSectionTitle => 'Active Phases';

  @override
  String get activePhasesMapTitle => 'Phase Locations';

  @override
  String get reviewScreenTitle => 'Phase Review';

  @override
  String get profileScreenTitle => 'Profile';

  @override
  String get notificationsScreenTitle => 'Notifications';

  @override
  String get retry => 'Try again';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get qualityControl => 'Quality Control';

  @override
  String get pending => 'Pending';

  @override
  String get withGps => 'With GPS';

  @override
  String get allReviewedMessage =>
      'All phases reviewed!\nNo pending items at the moment.';

  @override
  String get awaitingReview => 'Awaiting review';

  @override
  String seeAll(int count) {
    return 'See all ($count)';
  }

  @override
  String get tabList => 'List';

  @override
  String get tabMap => 'Map';

  @override
  String get noLocationAvailable => 'No location';

  @override
  String get startedAt => 'Started';

  @override
  String get worker => 'Worker';

  @override
  String get phase => 'Phase';

  @override
  String get project => 'Project';

  @override
  String get summary => 'Summary';

  @override
  String get pendingReviews => 'Pending Reviews';

  @override
  String get noPhaseGps => 'No phases have GPS coordinates';

  @override
  String get cancel => 'Cancel';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get approvePhaseTitle => 'Approve phase?';

  @override
  String get rejectPhaseTitle => 'Reject phase?';

  @override
  String get approvePhaseConfirm =>
      'The phase will be marked as completed and the worker will be notified.';

  @override
  String get rejectPhaseConfirm =>
      'The phase will be returned to the worker to correct with your comment.';

  @override
  String get rejectCommentRequired =>
      'Please write the reason for rejection before continuing.';

  @override
  String get approvedSuccess => 'Phase approved successfully!';

  @override
  String get rejectedSuccess => 'Phase returned for correction.';

  @override
  String get inspectorCommentTitle => 'Inspector comment';

  @override
  String get commentNote => 'Optional for approval · Required for rejection';

  @override
  String get commentHint =>
      'Describe what you observed or the reason for rejection...';

  @override
  String get noReviewsWaiting => 'No phases awaiting review';

  @override
  String evidences(int count) {
    return '$count evidence(s)';
  }

  @override
  String get inspectPhase => 'Inspect phase';

  @override
  String get mapTitle => 'Project Map';

  @override
  String get projectsInExecution => 'Projects in execution';

  @override
  String get seeActivePhases => 'See active phases';
}
