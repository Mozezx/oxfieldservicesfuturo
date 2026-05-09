/** Labels for the unauthenticated client portal (no i18n provider on `/p/[token]`). */
export const portalCopy = {
  brand: 'OX Field Services',
  /** Subtitle below the org name on the timeline header */
  sharedSubtitle: 'shared a project timeline with you.',
  /** Default sharer name when the organization is unknown */
  sharedSubtitleFallback: 'The team',
  /** "Created" label that precedes the project createdAt date */
  createdLabel: 'Created',
  /** "powered by" label in the footer (logo follows) */
  poweredBy: 'Project timeline powered by',
  /** Empty state for a project with no photos yet */
  emptyTimelineTitle: 'No photos or videos yet',
  emptyTimelineSubtitle: 'Photos and videos will appear here as the team makes progress.',
  /** Label for media uploaded to the project without a specific phase */
  directEvidencePhaseLabel: 'Project',
  /** "Send a message" call-to-action collapsed below timeline */
  sendMessageCta: 'Send a message to the team',
  closeMessage: 'Close',
  progressTitle: 'Phase progress',
  statusProject: {
    draft: 'Draft',
    matched: 'Ready for assignment',
    contract_signed: 'Contract signed',
    active_escrow: 'Escrow active',
    in_execution: 'In progress',
    closing: 'Closing',
    closed: 'Closed',
    rejected: 'Rejected',
  } as Record<string, string>,
  statusPhase: {
    pending: 'Pending',
    in_progress: 'In progress',
    completed: 'Completed',
  } as Record<string, string>,
  photos: 'photos',
  viewGallery: 'View gallery',
  leaveComment: 'Comment',
  comments: 'Comments',
  submit: 'Send',
  namePlaceholder: 'Your name',
  messagePlaceholder: 'Write a message…',
  sending: 'Sending…',
  invoiceSection: 'Outstanding invoices',
  payNow: 'Pay now',
  due: 'Due',
  invalidLink: 'This link is invalid or has expired.',
  invoiceStatuses: {
    sent: 'Sent',
    overdue: 'Overdue',
  } as Record<string, string>,
  /** Overall progress (phases completed) */
  progressOverall: 'Overall progress',
  phaseProgressCounts: '{done} of {total} phases completed',
  identifyTitle: 'Get updates',
  /** Collapsed CTA — expands the identify form */
  identifyExpandCta: 'Get updates on this project →',
  identifySubtitle: 'Optional — share your name and email if you would like the team to reach you with updates.',
  identifyName: 'Name',
  identifyEmail: 'Email',
  identifySubmit: 'Keep me updated',
  identifySuccess: 'Thanks — we have saved your details.',
  identifyError: 'Could not save. Please try again.',
  openInApp: 'Open in app',
  downloadApp: 'Download',
  bannerTitle: 'Follow this project in the app for a smoother experience.',
  footerThanks: 'Thank you for your trust.',
} as const
