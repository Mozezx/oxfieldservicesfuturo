// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get agentTitle => 'OX Assistant';

  @override
  String get agentSubtitle => 'Field help';

  @override
  String get agentNewChat => 'New chat';

  @override
  String get agentHistory => 'History';

  @override
  String get agentClose => 'Close';

  @override
  String get agentEmptyTitle => 'Hi! How can I help?';

  @override
  String get agentEmptyHint => 'Ask about your jobs, schedule or payments.';

  @override
  String get agentSuggestion1 => 'Which jobs am I assigned to?';

  @override
  String get agentSuggestion2 => 'What\'s my schedule today?';

  @override
  String get agentSuggestion3 => 'How much was I paid this month?';

  @override
  String agentUsingTool(String tool) {
    return 'Checking $tool…';
  }

  @override
  String get agentThinking => 'Thinking…';

  @override
  String get agentLoadingThreads => 'Loading chats…';

  @override
  String get agentNoThreads => 'No chats yet.';

  @override
  String get agentConfirmLabel => 'Confirm action';

  @override
  String get agentConfirmGeneric => 'Confirm this action?';

  @override
  String get agentConfirm => 'Confirm';

  @override
  String get agentCancel => 'Cancel';

  @override
  String get agentPlaceholder => 'Type a message…';

  @override
  String get agentPlaceholderPending => 'Confirm the action above…';

  @override
  String get agentMicRecording => 'Recording… tap to stop';

  @override
  String get agentFeedbackTooltip => 'Send feedback (draw on screen)';

  @override
  String get agentAttach => 'Attach image';

  @override
  String get agentMicStart => 'Record voice';

  @override
  String get agentMicStop => 'Stop recording';

  @override
  String get agentAttachError => 'Couldn\'t upload the image.';

  @override
  String get agentMicError => 'Transcription failed.';

  @override
  String get agentMicDenied => 'Allow the microphone to use voice.';

  @override
  String get feedbackDrawHint => 'Draw on the screen to point things out';

  @override
  String get feedbackUndo => 'Undo';

  @override
  String get feedbackClear => 'Clear';

  @override
  String get feedbackCancel => 'Cancel';

  @override
  String get feedbackDone => 'Done';

  @override
  String get feedbackComposerTitle => 'Send feedback';

  @override
  String get feedbackNoShot => 'No screenshot — just write your note.';

  @override
  String get feedbackNoteLabel => 'Your note';

  @override
  String get feedbackNotePlaceholder =>
      'What do you think? What\'s wrong or could be better?';

  @override
  String get feedbackThemeLabel => 'Topic (optional)';

  @override
  String get feedbackThemePlaceholder => 'AI-suggested if left empty';

  @override
  String get feedbackSubmitError => 'Couldn\'t send. Try again.';

  @override
  String get feedbackSubmit => 'Send feedback';

  @override
  String get feedbackSavedTitle => 'Feedback sent!';

  @override
  String get feedbackSavedHint => 'Thanks — the team will review it.';

  @override
  String get feedbackClose => 'Close';

  @override
  String get appTitle => 'OX Worker';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Password';

  @override
  String get errorFieldRequired => 'Required field';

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
  String get errorInvalidEmail => 'Invalid e-mail';

  @override
  String get errorPasswordShort => 'Minimum 6 characters';

  @override
  String get errorPasswordMismatch => 'Passwords don\'t match';

  @override
  String commonErrorWithMessage(String message) {
    return 'Error: $message';
  }

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get loginSubtitle => 'Sign in to your worker account';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginOrContinueWith => 'or continue with';

  @override
  String get loginNoAccount => 'Don\'t have an account? ';

  @override
  String get loginRegisterLink => 'Sign up';

  @override
  String get registerTitle => 'Create worker account';

  @override
  String get registerNameLabel => 'Full name';

  @override
  String get registerConfirmPasswordLabel => 'Confirm password';

  @override
  String get registerButton => 'Create account';

  @override
  String get registerHasAccount => 'I already have an account';

  @override
  String get registerWorkerBadge => 'Worker account';

  @override
  String get forgotPasswordTitle => 'Forgot password?';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your e-mail and we\'ll send you a link to reset your password.';

  @override
  String get forgotPasswordSendButton => 'Send reset link';

  @override
  String get forgotPasswordSuccessTitle => 'E-mail sent!';

  @override
  String forgotPasswordSuccessBody(String email) {
    return 'Check your inbox at $email and click the link to reset your password.';
  }

  @override
  String get forgotPasswordBackToLogin => 'Back to login';

  @override
  String get resetPasswordTitle => 'New password';

  @override
  String get resetPasswordSubtitle => 'Enter and confirm your new password.';

  @override
  String get resetPasswordNewLabel => 'New password';

  @override
  String get resetPasswordConfirmLabel => 'Confirm new password';

  @override
  String get resetPasswordButton => 'Reset password';

  @override
  String get resetPasswordSuccess => 'Password reset successfully!';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingPage1Title => 'Opportunities for you';

  @override
  String get onboardingPage1Subtitle =>
      'See projects and invitations matching your skills and availability.';

  @override
  String get onboardingPage2Title => 'Execute with clarity';

  @override
  String get onboardingPage2Subtitle =>
      'Track phases, upload evidence and keep the client informed.';

  @override
  String get onboardingPage3Title => 'Get paid securely';

  @override
  String get onboardingPage3Subtitle =>
      'Payments via Stripe Connect after each phase is approved by the client.';

  @override
  String get navJobs => 'Jobs';

  @override
  String get navExecution => 'In Progress';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navPayments => 'Payments';

  @override
  String get navTools => 'Tools';

  @override
  String get navProfile => 'Profile';

  @override
  String get toolsTitle => 'Tools';

  @override
  String get toolsTabAll => 'All';

  @override
  String get toolsAvailable => 'Available';

  @override
  String get toolsInUse => 'In use';

  @override
  String toolsInUseBy(String name) {
    return 'In use by $name';
  }

  @override
  String get toolsYouHave => 'You have this';

  @override
  String get toolsLoadError => 'Could not load tools';

  @override
  String get toolsEmpty => 'No tools in this category';

  @override
  String get toolsEmptySubtitle =>
      'Tools will appear here when available for checkout';

  @override
  String get toolsRequest => 'Request';

  @override
  String get toolsReturn => 'Return';

  @override
  String get toolsUnavailable => 'Unavailable';

  @override
  String get toolsCategory => 'Category';

  @override
  String get toolsDetailTitle => 'Tool';

  @override
  String get toolsSearchHint => 'Search tools';

  @override
  String get toolsBadgeAwaitingAdmin => 'Awaiting admin';

  @override
  String toolsPendingHandoff(String name) {
    return 'Return pending · $name';
  }

  @override
  String get toolsRequestReturn => 'Request return';

  @override
  String get toolsAdminConfirmsReturnBody =>
      'An administrator confirms when the tool is back in storage.';

  @override
  String get toolsReturnAlreadyPendingTitle => 'Return already requested';

  @override
  String get toolsReturnAlreadyPendingBody =>
      'Wait for an administrator to confirm they received the tool.';

  @override
  String get toolsReturnRequestRecorded => 'Return request recorded';

  @override
  String get toolsEmptySearch => 'No tools match your search';

  @override
  String get pushChannelName => 'OX Notifications';

  @override
  String get pushChannelDescription => 'OX Field Services notifications';

  @override
  String get workerStatusAvailable => 'Available';

  @override
  String get workerStatusUnavailable => 'Unavailable';

  @override
  String workerRating(String rating) {
    return 'Rating: $rating';
  }

  @override
  String get defaultWorkerName => 'Worker';

  @override
  String get jobsActiveSection => 'MY ACTIVE JOBS';

  @override
  String get jobsAvailableSection => 'AVAILABLE JOBS FOR YOU';

  @override
  String get jobsNoActive => 'Your jobs will appear here';

  @override
  String get jobsNoActiveSubtitle =>
      'When you have assigned projects, they will be listed here.';

  @override
  String get jobsNoAvailable => 'Your work will appear here';

  @override
  String get jobsNoAvailableSubtitle =>
      'New jobs that match your profile will appear here when they become available.';

  @override
  String get jobsLoadError => 'Error loading jobs';

  @override
  String get jobCompatibility => 'Match: ';

  @override
  String get jobContinueExecution => 'Continue execution';

  @override
  String get jobViewDetails => 'View details';

  @override
  String phaseOrderLabel(int order) {
    return 'Phase $order';
  }

  @override
  String phaseOrderAndName(int order, String name) {
    return 'Phase $order — $name';
  }

  @override
  String get jobDetailTitle => 'Job Details';

  @override
  String get jobInfoSection => 'INFORMATION';

  @override
  String get jobPhasesPaymentsSection => 'PHASES & PAYMENTS';

  @override
  String get jobInfoDeadline => 'Deadline';

  @override
  String get jobInfoLocation => 'Location';

  @override
  String get jobInfoDescription => 'Description';

  @override
  String get jobTotal => 'Total';

  @override
  String get jobTimelineSection => 'ACTIVITY';

  @override
  String get jobTimelineLoadMore => 'Load more';

  @override
  String get jobTimelineEmpty => 'No activity yet.';

  @override
  String get jobTimelineFilter => 'Filter';

  @override
  String get jobTimelineFilterTitle => 'Event types';

  @override
  String get jobTimelineFilterHint => 'Leave all unchecked to show every type.';

  @override
  String get jobTimelineApply => 'Apply';

  @override
  String jobTimelinePaymentAmount(String amount) {
    return '€ $amount';
  }

  @override
  String get jobTimelineTypeEvidenceUploaded => 'Evidence uploaded';

  @override
  String get jobTimelineTypeWorkerComment => 'Comment';

  @override
  String get jobTimelineTypePhaseStarted => 'Phase started';

  @override
  String get jobTimelineTypePhaseValidated => 'Phase validated';

  @override
  String get jobTimelineTypePhaseRejected => 'Phase rejected';

  @override
  String get jobTimelineTypePaymentReleased => 'Payment released';

  @override
  String get jobAcceptedSuccess => 'Job accepted successfully!';

  @override
  String get jobsNoContractError =>
      'No contract found for this project. Wait for admin assignment.';

  @override
  String get jobAcceptButton => 'Accept Job';

  @override
  String get jobDeclineButton => 'Decline';

  @override
  String get jobAwaitingPaymentMsg =>
      'Contract signed. Waiting for the client to make the payment to start execution.';

  @override
  String get jobAwaitingStartMsg =>
      'Payment confirmed! The project will be activated shortly and phases will appear in the \"In Progress\" tab.';

  @override
  String get jobAcceptDialogTitle => 'Accept Job';

  @override
  String get jobAcceptDialogContent =>
      'By accepting, you commit to executing all phases as agreed. Do you want to continue?';

  @override
  String get dialogAccept => 'Accept';

  @override
  String get statusInExecution => 'In execution';

  @override
  String get statusActiveEscrow => 'Active escrow';

  @override
  String get statusContractSigned => 'Contract signed';

  @override
  String get executionTitle => 'In Progress';

  @override
  String executionYourPhases(int count) {
    return 'YOUR PHASES ($count)';
  }

  @override
  String executionFullProjectPhases(int count) {
    return 'Full project: $count phases';
  }

  @override
  String get executionViewAllPhases => 'View all phases';

  @override
  String get jobRoleLeadWorker => 'Lead worker';

  @override
  String get jobRoleFieldWorker => 'Field worker';

  @override
  String get jobRoleSupervisor => 'Supervisor';

  @override
  String get jobMyRoleSection => 'YOUR ROLE';

  @override
  String jobTeamSizeLabel(int count) {
    return 'Team: $count workers on this project';
  }

  @override
  String get jobsEmptyAssignedTitle => 'No projects assigned to you right now.';

  @override
  String get jobsEmptyAssignedSubtitle =>
      'Contact your admin to be assigned to a project.';

  @override
  String get executionNoPhases => 'No work yet';

  @override
  String get executionNoPhasesSubtitle =>
      'When there are phases in progress, they will appear here.';

  @override
  String executionLoadError(String error) {
    return 'Error loading phases: $error';
  }

  @override
  String get phaseExecutionTitle => 'Phase Execution';

  @override
  String get phaseChecklist => 'PHASE CHECKLIST';

  @override
  String get phaseChecklistItemMaterials => 'Materials prepared';

  @override
  String get phaseChecklistItemPpe => 'PPE in use';

  @override
  String get phaseChecklistItemWorkStarted => 'Work started';

  @override
  String get phaseChecklistItemSafety => 'Safety check';

  @override
  String get phaseChecklistItemPhotoDoc => 'Photo documentation';

  @override
  String get phaseEvidences => 'EVIDENCE';

  @override
  String phaseEvidenceCount(int images, int videos) {
    return '$images photo(s) • $videos video(s)';
  }

  @override
  String phaseAmountLabel(String amount) {
    return '€ $amount in this phase';
  }

  @override
  String get phaseReadyMsg =>
      'Ready to start? Begin the phase to unlock evidence uploads.';

  @override
  String get phaseStartButton => 'Start Phase';

  @override
  String get phaseErrorNotFound => 'Phase not found.';

  @override
  String get phaseErrorNeedEvidenceBeforeSubmit =>
      'Upload at least one piece of evidence before submitting for review.';

  @override
  String get phaseAddMedia => 'Add photo / video';

  @override
  String get phaseSubmitButton => 'Mark phase complete';

  @override
  String get phaseAddMinPhotos => 'Add at least 3 photos/videos to submit';

  @override
  String get phaseAddRequiredMedia =>
      'You must upload 1 photo and 1 video (30s to 1m30s).';

  @override
  String get phaseUploadQueueing => 'Preparing offline upload';

  @override
  String get phaseUploadPhoto => 'Uploading photo';

  @override
  String get phaseUploadVideo => 'Uploading video';

  @override
  String get phaseUploadFinishing => 'Finalizing upload';

  @override
  String get phaseOutboxSyncing => 'Syncing evidence...';

  @override
  String get phaseOutboxFailed => 'Failed to sync evidence. Please try again.';

  @override
  String get phaseOutboxPending => 'Evidence saved offline and pending sync.';

  @override
  String get phaseOutboxSendNow => 'Send now';

  @override
  String get phaseReworkRequested => 'Rework requested';

  @override
  String get phaseReworkHint => 'Add new evidence and resend for review.';

  @override
  String get phaseAiChecklistTitle => 'PHASE AI CHECKLIST';

  @override
  String get phaseAiChecklistRequiresPhoto => 'photo recommended';

  @override
  String get phaseAiWalkthroughButton => 'AI phase walkthrough';

  @override
  String get phaseAiWalkthroughProcessing =>
      'Processing with AI... this may take a few seconds';

  @override
  String get phaseAiWalkthroughError =>
      'Could not process the AI walkthrough. Continue the phase normally.';

  @override
  String get phaseAiWalkthroughEmpty => 'AI did not return items this time.';

  @override
  String get phaseAiWalkthroughSheetTitle => 'AI Generated Checklist';

  @override
  String get phaseAiWalkthroughRequiresPhoto =>
      'Recommended to capture with photo';

  @override
  String get phaseAiWalkthroughDiscard => 'Discard';

  @override
  String get phaseAiWalkthroughSaved => 'AI checklist prepared for this phase.';

  @override
  String get phaseAiWalkthroughSave => 'Save checklist';

  @override
  String get phaseAwaitingReview =>
      'Waiting for the client to review and validate the phase.';

  @override
  String get phaseSubmittedSuccess => 'Phase marked complete!';

  @override
  String get phaseStartedSuccess =>
      'Phase started! You can now upload evidence.';

  @override
  String get phaseSubmitDialogTitle => 'Complete phase';

  @override
  String get phaseSubmitDialogContent =>
      'Evidence is available for the client to view. Payment will be requested by the project manager.';

  @override
  String get dialogSend => 'Submit';

  @override
  String get phaseNoActiveTitle => 'No phases in progress';

  @override
  String get phaseNoActiveSubtitle =>
      'Accept an available job to start executing your phases.';

  @override
  String get phaseStatusInProgress => 'In progress';

  @override
  String get phaseStatusUnderReview => 'Under review';

  @override
  String get phaseStatusEvidenceUploaded => 'Evidence uploaded';

  @override
  String get phaseStatusValidated => 'Completed';

  @override
  String get phaseStatusRejected => 'Rejected';

  @override
  String get phaseStatusPending => 'Pending';

  @override
  String get phaseStatusAwaitingStart => 'Awaiting start';

  @override
  String uploadTitle(int count) {
    return 'Evidence ($count/2)';
  }

  @override
  String get uploadNoPhoto => 'No photo selected';

  @override
  String get uploadMinPhotos => 'Minimum 3 photos to submit the phase';

  @override
  String get uploadNoMediaSelected => 'No evidence selected';

  @override
  String get uploadNeedPhotoAndVideo =>
      'Required: 1 photo and 1 video between 30s and 1m30s';

  @override
  String get uploadSelectedPhoto => 'Selected photo';

  @override
  String get uploadSelectedVideo => 'Selected video';

  @override
  String uploadSelectedVideoWithDuration(String duration) {
    return 'Selected video ($duration)';
  }

  @override
  String get uploadRecordVideo => 'Record video';

  @override
  String get uploadVideoFromGallery => 'Video from gallery';

  @override
  String get uploadConfirmRequired => 'Upload photo and video';

  @override
  String get uploadVideoDurationInvalid =>
      'Video must be between 30s and 1m30s.';

  @override
  String get uploadTakePhoto => 'Take photo';

  @override
  String get uploadFromGallery => 'From gallery';

  @override
  String uploadConfirmButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirm ($count files)',
      one: 'Confirm (1 file)',
    );
    return '$_temp0';
  }

  @override
  String get uploadUploading => 'Uploading...';

  @override
  String get uploadSuccess => 'Evidence uploaded successfully!';

  @override
  String uploadError(String error) {
    return 'Upload error: $error';
  }

  @override
  String get evidenceAiCaptionTitle => 'AI caption';

  @override
  String get evidenceAiCaptionLoading => 'Generating caption...';

  @override
  String get evidenceAiCaptionUnavailable => 'Caption unavailable';

  @override
  String get evidenceAiCaptionGenerate => 'Generate with AI';

  @override
  String get evidenceAiCaptionGenerateError => 'Could not generate AI caption.';

  @override
  String get evidenceAiCaptionEditTitle => 'Edit caption';

  @override
  String get evidenceAiCaptionEditHint => 'Briefly describe the evidence';

  @override
  String get voiceRecorderMicPermissionRequired =>
      'Microphone permission is required to record.';

  @override
  String get voiceRecorderMicUnavailable => 'Microphone unavailable.';

  @override
  String get voiceRecorderTitle => 'Voice comment';

  @override
  String get voiceRecorderHint =>
      'Record a short message. It will be sent with the comment.';

  @override
  String get voiceRecorderStopAndSend => 'Stop and send';

  @override
  String get voiceRecorderStartRecording => 'Start recording';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsEmpty => 'No notifications';

  @override
  String get notificationsLoadError => 'Error loading';

  @override
  String notificationsLoadErrorWithDetail(String error) {
    return 'Error loading: $error';
  }

  @override
  String get paymentsTitle => 'My Payments';

  @override
  String get paymentsTotalReceived => 'TOTAL RECEIVED';

  @override
  String get paymentsReleasedLabel =>
      'Direct agreement with contractor (outside OX)';

  @override
  String get paymentsLoadError => 'Error loading payments';

  @override
  String get paymentsEmpty => 'No payments yet';

  @override
  String get paymentsEmptySubtitle =>
      'Job payments are arranged directly with the contractor.';

  @override
  String get paymentsConnectSetupMessage =>
      'Set up your account to receive payouts. Same secure Stripe flow as in your profile.';

  @override
  String get paymentStatusReleased => 'Released';

  @override
  String paymentStatusReleasedOn(String date) {
    return 'Released on $date';
  }

  @override
  String get paymentStatusPending => 'Awaiting release';

  @override
  String get paymentDefaultTitle => 'Payment';

  @override
  String get profileTitle => 'My Profile';

  @override
  String get profileLogoutTitle => 'Sign out';

  @override
  String get profileLogoutConfirm => 'Do you want to sign out?';

  @override
  String get profileStatusSection => 'STATUS';

  @override
  String get profileSkillsSection => 'SKILLS';

  @override
  String get profileAvailabilityLabel => 'Availability';

  @override
  String get profileShelterLabel => 'Shelter Certification';

  @override
  String get profileCertifiedValue => 'Certified';

  @override
  String get profileNotCertifiedValue => 'Not certified';

  @override
  String get profileSkillsHint => 'Tap skills to select them';

  @override
  String get profileMarkUnavailable => 'Mark as Unavailable';

  @override
  String get profileMarkAvailable => 'Mark as Available';

  @override
  String profileSignoutError(String error) {
    return 'Sign out error: $error';
  }

  @override
  String get profilePhotoTitle => 'Profile photo';

  @override
  String get profilePhotoChangeHint => 'Tap to change';

  @override
  String get profilePhotoGallery => 'Gallery';

  @override
  String get profilePhotoCamera => 'Camera';

  @override
  String get profilePhotoRemove => 'Remove photo';

  @override
  String get profilePhotoPromptTitle => 'Add a profile photo';

  @override
  String get profilePhotoPromptBody =>
      'It helps personalize your account. You can change it later in profile settings.';

  @override
  String get profilePhotoPromptLater => 'Not now';

  @override
  String get profilePhotoUploadError =>
      'Could not upload the photo. Please try again.';

  @override
  String get profilePhotoSizeError => 'Image is too large (max 5 MB).';

  @override
  String get profilePhotoTypeError => 'Use JPEG or PNG.';

  @override
  String get profilePhotoRemoveMessage =>
      'The photo will be removed from your account.';

  @override
  String get bankSection => 'PAYMENT ACCOUNT';

  @override
  String get bankNotStartedDesc =>
      'Tap Set up to create your Connect account and enter bank details on Stripe\'s secure form.';

  @override
  String get bankConfigureButton => 'Set up now';

  @override
  String get bankPendingDesc =>
      'Your account was created, but some information is still needed to start receiving:';

  @override
  String get bankContinueButton => 'Continue setup';

  @override
  String get bankActivePaymentInfo =>
      'Payments are deposited within 2 business days after each phase is validated by the client.';

  @override
  String get bankUpdateButton => 'Update bank details';

  @override
  String get bankRestrictedDefault =>
      'There are pending issues blocking your payouts.';

  @override
  String get bankResolveButton => 'Resolve issues';

  @override
  String get bankStatusActive => 'Active';

  @override
  String get bankStatusPending => 'Under review';

  @override
  String get bankStatusRestricted => 'Suspended';

  @override
  String get bankStatusNotConfigured => 'Not configured';

  @override
  String get bankAccountDefault => 'Bank account';

  @override
  String get bankOnboardingError => 'Could not open onboarding link';

  @override
  String get bankRetryButton => 'Try again';

  @override
  String bankStatusError(String error) {
    return 'Error checking status: $error';
  }

  @override
  String get bankReqFullName => 'Full name';

  @override
  String get bankReqBirthDate => 'Date of birth';

  @override
  String get bankReqIdDocument => 'Identity document';

  @override
  String get bankReqAddress => 'Home address';

  @override
  String get bankReqBankData => 'Bank details (IBAN or account)';

  @override
  String get bankReqStripeTerms => 'Accept Stripe terms';

  @override
  String get bankReqProfile => 'Professional profile';

  @override
  String get bankStripeDisabledPastDue =>
      'Some information is missing or overdue. Finish your details in Stripe to receive payouts again.';

  @override
  String get bankStripeDisabledPendingVerification =>
      'Stripe is verifying your information. Check back later, or complete any extra steps they request.';

  @override
  String get bankStripeDisabledUnderReview =>
      'Your account is under review. Wait for an update, or add information if Stripe asks.';

  @override
  String get bankStripeDisabledRejected =>
      'Stripe did not accept this payment account. Contact OX support if you need help.';

  @override
  String get bankReqProductDescription =>
      'Description of your activity or services';

  @override
  String get bankReqBusinessType => 'Business type (individual or company)';

  @override
  String get bankReqRepresentativeDetails => 'Legal representative details';

  @override
  String get bankReqRepresentativeAddress => 'Representative’s address';

  @override
  String get bankReqCompanyInfo => 'Company information';

  @override
  String get bankReqContactEmailPhone => 'Contact email or phone';

  @override
  String get bankReqWebsiteOrSocial => 'Business website or online presence';

  @override
  String get bankReqAdditionalVerification =>
      'Extra document or verification requested by Stripe';

  @override
  String get bankReqFallbackStripeForm =>
      'Missing information — complete it in Stripe’s secure form';

  @override
  String get bankConnectBrowserHint =>
      'Opens Stripe in the browser. When done, return to this app to refresh your account status.';

  @override
  String get stripeConnectBannerMessage =>
      'Payment account incomplete. Finish setup in your profile to receive transfers.';

  @override
  String get stripeConnectBannerCta => 'Go to profile';

  @override
  String get notifUserWelcomeTitle => 'Welcome to OX Field Service';

  @override
  String get notifUserWelcomeBody => 'Your account was created successfully.';

  @override
  String get notifWorkerInvitedTitle => 'Project invitation';

  @override
  String notifWorkerInvitedBody(String projectTitle) {
    return 'You have been selected for the project \"$projectTitle\".';
  }

  @override
  String get notifWorkerAssignedTitle => 'Assignment confirmed';

  @override
  String notifWorkerAssignedBody(String projectTitle) {
    return 'You are assigned to the project \"$projectTitle\".';
  }

  @override
  String get notifContractCreatedTitle => 'New contract';

  @override
  String notifContractCreatedBody(String projectTitle) {
    return 'You have been assigned to the project \"$projectTitle\". Sign the contract to continue.';
  }

  @override
  String get notifContractSignedWorkerTitle => 'Contract signed';

  @override
  String notifContractSignedWorkerBody(String projectTitle) {
    return 'You signed the contract for project \"$projectTitle\".';
  }

  @override
  String get notifEscrowHeldTitle => 'Payment in escrow';

  @override
  String notifEscrowHeldBody(String projectTitle) {
    return 'The value of project \"$projectTitle\" is held in escrow.';
  }

  @override
  String get notifProjectActivatedTitle => 'Project active';

  @override
  String notifProjectActivatedBody(String projectTitle) {
    return 'The project \"$projectTitle\" is underway.';
  }

  @override
  String get notifPhaseStartedTitle => 'Phase started';

  @override
  String notifPhaseStartedBody(String phaseName, String projectTitle) {
    return 'Phase \"$phaseName\" of project \"$projectTitle\" has been started.';
  }

  @override
  String get notifPhaseValidatedWorkerTitle => 'Phase approved';

  @override
  String notifPhaseValidatedWorkerBody(String phaseName, String projectTitle) {
    return 'Your phase \"$phaseName\" was approved in \"$projectTitle\".';
  }

  @override
  String get notifPhaseRejectedWorkerTitle => 'Phase rejected';

  @override
  String notifPhaseRejectedWorkerBody(String phaseName, String projectTitle) {
    return 'Phase \"$phaseName\" of \"$projectTitle\" was rejected and needs adjustments.';
  }

  @override
  String get notifPaymentTransferredWorkerTitle => 'Transfer received';

  @override
  String notifPaymentTransferredWorkerBody(String amount, String projectTitle) {
    return '€ $amount was credited for project \"$projectTitle\".';
  }

  @override
  String get notifEscrowReleasedWorkerTitle => 'Payment released';

  @override
  String notifEscrowReleasedWorkerBody(String projectTitle) {
    return 'The payment for project \"$projectTitle\" has been released.';
  }

  @override
  String get notifProjectClosedTitle => 'Project closed';

  @override
  String notifProjectClosedBody(String projectTitle) {
    return 'The project \"$projectTitle\" has been closed.';
  }

  @override
  String get notifWorkerRatedTitle => 'New rating';

  @override
  String notifWorkerRatedBody(String score, String projectTitle) {
    return 'You received a rating of $score for project \"$projectTitle\".';
  }

  @override
  String get notifProjectCreatedClientTitle => 'Project created';

  @override
  String notifProjectCreatedClientBody(String projectTitle) {
    return 'The project \"$projectTitle\" was created.';
  }

  @override
  String get notifProjectCreatedAdminTitle => 'New project';

  @override
  String notifProjectCreatedAdminBody(String projectTitle) {
    return 'The client created the project \"$projectTitle\".';
  }

  @override
  String get notifProjectInValidationTitle => 'Project in validation';

  @override
  String notifProjectInValidationBody(String projectTitle) {
    return '\"$projectTitle\" was sent for validation.';
  }

  @override
  String get notifProjectMatchedTitle => 'Project in progress';

  @override
  String notifProjectMatchedBody(String projectTitle) {
    return '$projectTitle is in progress and awaiting execution.';
  }

  @override
  String get notifProjectClosingTitle => 'Project closing';

  @override
  String notifProjectClosingBody(String projectTitle) {
    return 'All phases of \"$projectTitle\" have been validated. Closing in progress.';
  }

  @override
  String get notifProjectRejectedTitle => 'Project rejected';

  @override
  String notifProjectRejectedBody(String projectTitle) {
    return 'The project \"$projectTitle\" was rejected.';
  }

  @override
  String get notifProjectUpdatedGenericTitle => 'Project updated';

  @override
  String notifProjectUpdatedGenericBody(String projectTitle) {
    return 'The status of project \"$projectTitle\" changed.';
  }

  @override
  String get notifPhaseEvidenceUploadedClientTitle => 'New updates';

  @override
  String notifPhaseEvidenceUploadedClientBody(
      String workerName, String phaseName, String projectTitle) {
    return '$workerName sent updates to $phaseName.';
  }

  @override
  String get notifPhaseEvidenceUploadedAdminTitle => 'New updates';

  @override
  String notifPhaseEvidenceUploadedAdminBody(
      String workerName, String projectTitle, String phaseName) {
    return '$workerName sent updates to $phaseName.';
  }

  @override
  String get notifPhaseUnderReviewClientTitle => 'Phase under review';

  @override
  String notifPhaseUnderReviewClientBody(
      String phaseName, String projectTitle) {
    return 'Phase \"$phaseName\" of \"$projectTitle\" is awaiting your validation.';
  }

  @override
  String get notifPhaseValidatedClientTitle => 'Phase validated';

  @override
  String notifPhaseValidatedClientBody(String phaseName, String projectTitle) {
    return 'Phase \"$phaseName\" of project \"$projectTitle\" was validated.';
  }

  @override
  String get notifPhaseRejectedClientTitle => 'Rejection recorded';

  @override
  String notifPhaseRejectedClientBody(String phaseName, String projectTitle) {
    return 'Phase \"$phaseName\" was marked as rejected on project \"$projectTitle\".';
  }

  @override
  String get notifContractSignedClientTitle => 'Contract signed';

  @override
  String notifContractSignedClientBody(String projectTitle) {
    return 'The contract for project \"$projectTitle\" was signed by the worker.';
  }

  @override
  String get notifContractSignedAdminTitle => 'Contract signed';

  @override
  String notifContractSignedAdminBody(String projectTitle) {
    return 'Project \"$projectTitle\" — contract signed.';
  }

  @override
  String get notifEscrowReleasedClientTitle => 'Payment completed';

  @override
  String notifEscrowReleasedClientBody(String projectTitle) {
    return 'The payment for project \"$projectTitle\" was transferred successfully.';
  }

  @override
  String get notifPaymentTransferredAdminTitle => 'Payment transferred';

  @override
  String notifPaymentTransferredAdminBody(String projectTitle) {
    return 'Project \"$projectTitle\" — transfer to worker recorded.';
  }

  @override
  String get notifPaymentFailedTitle => 'Payment failed';

  @override
  String notifPaymentFailedBody(String projectTitle) {
    return 'Could not complete payment for project \"$projectTitle\".';
  }

  @override
  String get notifPaymentFailedAdminTitle => 'Payment failed';

  @override
  String notifPaymentFailedAdminBody(String projectTitle) {
    return 'Project \"$projectTitle\" — payment failed.';
  }

  @override
  String get offlineBanner => 'Offline mode';

  @override
  String pendingActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending actions',
      one: '1 pending action',
    );
    return '$_temp0';
  }

  @override
  String failedActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed actions',
      one: '1 failed action',
    );
    return '$_temp0';
  }

  @override
  String staleDataAt(String time) {
    return 'Offline cache from $time';
  }

  @override
  String get outboxTrayTitle => 'Synchronization';

  @override
  String get outboxRetry => 'Retry now';

  @override
  String get outboxDiscard => 'Discard';

  @override
  String get outboxFailedPermanent => 'Permanent failure';

  @override
  String get actionEnqueuedOffline => 'Action queued for sync';

  @override
  String get navProjects => 'Projects';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonSeeAll => 'See all';

  @override
  String get loginWelcomeBack => 'Welcome back';

  @override
  String get registerSubtitle => 'Create your worker account';

  @override
  String get languageSelectorTitle => 'Language';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeHeaderSubtitle => 'See your projects for today';

  @override
  String get homeQuickActionMyProjects => 'My Projects';

  @override
  String get homeQuickActionMap => 'Map';

  @override
  String get workerMapTitle => 'Project map';

  @override
  String get workerMapEmpty =>
      'No projects with an address to show on the map.';

  @override
  String workerMapGeocodeWarning(int count) {
    return '$count projects could not be placed on the map.';
  }

  @override
  String get workerMapLocationPermissionDenied =>
      'Location permission is needed to center the map on your position.';

  @override
  String get homeRecentActivity => 'Recent Activity';

  @override
  String get homeNoRecentActivity => 'No recent activity';

  @override
  String get homeNoRecentPhotos => 'No recent photos from your projects yet.';

  @override
  String homeActivityDaysShort(int days) {
    return '${days}d';
  }

  @override
  String get homeMyWork => 'My Work';

  @override
  String get homeFilterRecent => 'Recent';

  @override
  String get homeFilterActive => 'Active';

  @override
  String get homeFilterFavorites => 'Phases';

  @override
  String get homeDateFilterAll => 'All days';

  @override
  String get homeDateFilterToday => 'Today';

  @override
  String get homeDateFilterTomorrow => 'Tomorrow';

  @override
  String get homeDateFilterPhaseless => 'No Phases';

  @override
  String get homeOpenExecution => 'Open execution';

  @override
  String get homeNoPhaselessProjects => 'No phaseless projects';

  @override
  String get homeNoPhaselessProjectsSubtitle =>
      'All your projects have phases configured';

  @override
  String get homeNoAssignedProjectTitle => 'No project assigned yet';

  @override
  String get homeNoAssignedProjectSubtitle =>
      'When a project is assigned, it will appear here.';

  @override
  String get homeNoProjectFound => 'No projects found';

  @override
  String get homeNoProjectFoundSubtitle =>
      'Projects assigned to you will appear here';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeTeamSectionTitle => 'My crew';

  @override
  String get homeTeamMembersLabel => 'Members';

  @override
  String get homeTeamProjectsLabel => 'Projects';

  @override
  String get homeTeamEmpty =>
      'You are not in a crew yet. Your admin can add workers to a crew.';

  @override
  String get homeTeamYou => 'You';

  @override
  String get homeTeamNoSharedProjects => 'No projects linked to this crew yet.';

  @override
  String get homeProjectPeersTitle => 'People on your projects';

  @override
  String get homeCrewGroupsTitle => 'Crews';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get projectsSearchHint => 'Search projects...';

  @override
  String get projectsFilterAll => 'All';

  @override
  String get projectsFilterActive => 'Active';

  @override
  String get projectsFilterCompleted => 'Completed';

  @override
  String get projectsUnavailableTitle => 'No projects available now';

  @override
  String get projectsUnavailableSubtitle =>
      'When projects are available for you, they will appear here.';

  @override
  String get projectsLoadFailedTitle => 'Could not load projects';

  @override
  String get projectsEmptyTitle => 'No projects';

  @override
  String get projectsEmptySubtitle => 'Your assigned projects appear here';

  @override
  String projectsNoResults(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String get projectsStatusSign => 'Sign';

  @override
  String get projectsStatusActive => 'Active';

  @override
  String get projectsRoleLead => 'Lead';

  @override
  String get projectsRoleField => 'Field';

  @override
  String get projectsTeamLabel => 'Team';

  @override
  String projectsPhasesProgress(int done, int total) {
    return '$done/$total phases';
  }

  @override
  String get projectStatusAwaiting => 'Awaiting';

  @override
  String get projectStatusClosing => 'Closing';

  @override
  String get projectStatusClosed => 'Closed';

  @override
  String get cameraTitle => 'Camera';

  @override
  String get cameraChooseModeHint => 'Choose a mode below to open camera';

  @override
  String get cameraVideoMode => 'Video';

  @override
  String cameraCaptureError(String error) {
    return 'Capture error: $error';
  }

  @override
  String get cameraNoActivePhase =>
      'No active phase found. Open a project first.';

  @override
  String get cameraNoActivePhaseShort => 'No active phase';

  @override
  String cameraAddedToPhase(String phaseName) {
    return 'Added to phase \"$phaseName\"';
  }

  @override
  String get cameraPreviewTitle => 'Preview';

  @override
  String get cameraCapturedVideo => 'Captured video';

  @override
  String get cameraAiCaptionHint =>
      'AI caption is generated automatically after sending for review.';

  @override
  String get cameraPhaseLoading => 'Loading phase…';

  @override
  String get cameraTargetPhaseLabel => 'Send to phase';

  @override
  String get phaseStartingAutomatically => 'Starting the phase automatically…';

  @override
  String cameraActivePhase(String phaseName) {
    return 'Active phase: $phaseName';
  }

  @override
  String get cameraDiscard => 'Discard';

  @override
  String get cameraAddToPhase => 'Add to phase';

  @override
  String get evidenceCommentsTitle => 'Evidence';

  @override
  String get evidenceCommentsSaveError => 'Could not save the comment.';

  @override
  String get evidenceCommentsSendAudioError => 'Could not send audio.';

  @override
  String get evidenceCommentsDeleteError => 'Could not delete comment.';

  @override
  String get evidenceCommentsNow => 'now';

  @override
  String evidenceCommentsMinutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String evidenceCommentsHoursAgo(int hours) {
    return '$hours h ago';
  }

  @override
  String evidenceCommentsLoadError(String error) {
    return 'Error loading comments: $error';
  }

  @override
  String evidenceCommentsCount(int count) {
    return 'Comments ($count)';
  }

  @override
  String get evidenceCommentsEmpty => 'No comments yet.';

  @override
  String get evidenceCommentsDeleteAction => 'Delete comment';

  @override
  String get evidenceCommentsListenAudio => 'Listen audio';

  @override
  String get evidenceCommentsInputHint => 'Add comment...';

  @override
  String get uploadOpenSettings => 'Settings';

  @override
  String get uploadEnableLocationHint =>
      'Enable location in settings to record where the photo was taken.';

  @override
  String get uploadGpsFetching => 'Getting location';

  @override
  String get uploadGpsCaptured => 'Location captured';

  @override
  String get uploadGpsUnavailable => 'No location';

  @override
  String get uploadOfflineSavedHint =>
      'When you confirm, evidence is saved on the device and sent when internet is available.';

  @override
  String phaseDraftReady(int photos, int videos) {
    return 'Draft ready: $photos photo(s) and $videos video(s).';
  }

  @override
  String get phaseSelectAtLeastPhotoAndVideo =>
      'Select at least 1 photo and 1 video.';

  @override
  String get phaseAddPhotoOrVideo => 'Add Photo / Video';

  @override
  String phaseLocalQueueSummary(int total, int photos, int videos) {
    return 'Local queue: $total file(s) - $photos photo(s) - $videos video(s)';
  }

  @override
  String get phaseSignatureDoneTitle => 'Conclusion signed';

  @override
  String get phaseSignatureTitle => 'Conclusion signature';

  @override
  String get phaseSignatureDoneSubtitle => 'Signature registered successfully.';

  @override
  String get phaseSignaturePendingSubtitle =>
      'Complete checklist to unlock signature.';

  @override
  String get phaseSignConclusionAction => 'Sign conclusion';

  @override
  String get phaseSignSheetTitle => 'Sign phase conclusion';

  @override
  String get phaseSignAboveHint => 'Sign above';

  @override
  String get phaseResponsibleRole => 'Role: Technical Responsible';

  @override
  String get phaseEmptySignatureError => 'Empty signature. Sign to continue.';

  @override
  String get phaseSignatureSavedSuccess => 'Signature registered successfully';

  @override
  String get phaseConfirmSignatureAction => 'Confirm signature';

  @override
  String get phaseAddContentTitle => 'Add content';

  @override
  String get phaseAddContentSubtitle =>
      'Choose camera capture or gallery multiselect.';

  @override
  String get phaseCaptureMediaAction => 'Capture (photo or video)';

  @override
  String get phaseGalleryMultiSelectAction => 'Gallery (multi-select)';

  @override
  String phaseQueueUpdated(int total, int photos, int videos) {
    return 'Queue updated: +$total file(s) ($photos photo(s), $videos video(s)).';
  }

  @override
  String get cameraSendToProject => 'Send to project';

  @override
  String cameraSendBatchToProject(int count) {
    return 'Send $count to project';
  }

  @override
  String cameraAddBatchToPhase(int count) {
    return 'Add $count to phase';
  }

  @override
  String get cameraAddMore => 'Add more';

  @override
  String get cameraDiscardItem => 'Remove this item';

  @override
  String cameraUploadingProgress(int current, int total) {
    return 'Sending $current of $total…';
  }

  @override
  String cameraBatchPartial(int success, int failed) {
    return '$success sent, $failed failed';
  }

  @override
  String cameraBatchEnqueued(int count) {
    return '$count items queued — uploading in background';
  }

  @override
  String projectUploadInProgress(int current, int total) {
    return 'Sending $current of $total…';
  }

  @override
  String projectUploadFailed(int count) {
    return '$count failed — tap to retry';
  }

  @override
  String get projectUploadBackground => 'Uploading files in the background…';

  @override
  String get projectOverviewTabProject => 'Project';

  @override
  String get projectOverviewSelectPhaseForMedia =>
      'Tap a phase below — camera uploads go to the selected phase.';

  @override
  String get projectOverviewPhaseCompletedNoMedia =>
      'This phase is already completed. Choose another phase.';

  @override
  String get projectOverviewPhaseNoMediaStatus =>
      'Cannot attach media for this phase in its current status.';

  @override
  String get projectOverviewPhaseInvalid =>
      'This phase does not belong to this project.';

  @override
  String projectOverviewMediaSection(int count) {
    return 'Media ($count)';
  }

  @override
  String get projectOverviewMediaEmpty => 'No media yet';

  @override
  String get jobTabPhases => 'Phases';

  @override
  String get jobTabActivity => 'Activity';

  @override
  String get jobTabDocs => 'Docs';

  @override
  String get jobNoPhasesRegistered => 'No phases registered';

  @override
  String get jobProjectPhasesSection => 'PROJECT PHASES';

  @override
  String get jobDocumentsSection => 'DOCUMENTS';

  @override
  String get jobAddDocument => 'Add document';

  @override
  String get jobNoDocuments => 'No document uploaded';

  @override
  String get jobDocumentUploadedSuccess => 'Document uploaded successfully';

  @override
  String get jobDocumentTypeContract => 'Contract';

  @override
  String get jobDocumentTypeInspection => 'Inspection';

  @override
  String get jobDocumentTypeWorkOrder => 'Work order';

  @override
  String get jobDocumentTypeOther => 'Other';

  @override
  String get jobDocumentPreviewTitle => 'Preview';

  @override
  String get nativeCameraNoCameraFound => 'No camera found.';

  @override
  String get nativeCameraOpenFailed => 'Could not open camera.';

  @override
  String get nativeCameraInitFailed => 'Failed to initialize camera.';

  @override
  String get nativeCameraCapturePhotoError => 'Error capturing photo.';

  @override
  String get nativeCameraDone => 'Done';

  @override
  String get nativeCameraBack => 'Back';

  @override
  String get timerSectionLabel => 'TIME ON SITE';

  @override
  String get timerStart => 'Start execution';

  @override
  String get timerPause => 'Pause';

  @override
  String get timerResume => 'Resume';

  @override
  String get timerComplete => 'Complete phase';

  @override
  String get timerInsideSite => 'On site';

  @override
  String get timerOutsideSite => 'Off site — paused';

  @override
  String get timerLocationUnknown => 'Location unknown';

  @override
  String get timerStatusIdle => 'Ready to start';

  @override
  String get timerStatusRunning => 'Running';

  @override
  String get timerStatusPausedManual => 'Paused manually';

  @override
  String get timerStatusPausedGeofence => 'Paused — you left the site';

  @override
  String get timerStatusClosing => 'Saving...';

  @override
  String get timerStatusStarting => 'Starting...';

  @override
  String get timerPermissionRequired => 'Grant ALWAYS location to track time';

  @override
  String get timerPermissionGrant => 'Grant permission';

  @override
  String timerOfflineQueued(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString events pending sync',
      one: '1 event pending sync',
    );
    return '$_temp0';
  }

  @override
  String get timerSyncedAllUp => 'All synced';

  @override
  String get timerNoGeofenceConfigured =>
      'This site has no geofence configured. Ask your admin.';

  @override
  String get timerAskAdmin => 'Ask admin';

  @override
  String get timerSegmentsLabel => 'Segments';

  @override
  String timerOpenedAt(String time) {
    return 'Started at $time';
  }

  @override
  String get timerStopConfirmTitle => 'Complete phase?';

  @override
  String get timerStopConfirmBody =>
      'The timer will be closed and the phase will move to review. This action cannot be undone.';

  @override
  String get timerStopConfirmAction => 'Complete phase';

  @override
  String get timerErrorTitle => 'Couldn\'t start';

  @override
  String get timerErrorAnotherActive =>
      'Another phase is active. Close it before starting this one.';

  @override
  String get timerGoToActivePhase => 'Go to phase';

  @override
  String get timerErrorLocationUnavailable =>
      'GPS unavailable. Check that location is enabled.';

  @override
  String get timerErrorNotAuthenticated =>
      'Session expired. Please sign in again.';

  @override
  String get timerErrorOutsideGeofence =>
      'You are outside the work site area. Get closer to start.';

  @override
  String timerErrorOutsideGeofenceDist(String dist, String max) {
    return 'You are $dist m from the site (max $max m). Get closer to start.';
  }

  @override
  String get timerErrorNotAssigned =>
      'You are no longer assigned to this phase. Contact your manager.';

  @override
  String get timerErrorPhaseInvalidStatus =>
      'This phase cannot be started right now. Refresh the page.';

  @override
  String get errorWrongCredentials =>
      'Incorrect email or password. Please check and try again.';

  @override
  String get errorEmailNotConfirmed =>
      'Please confirm your email before signing in. Check your inbox.';
}
