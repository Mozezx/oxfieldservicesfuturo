/**
 * Maps legacy phase statuses to simplified PAYMENTS_PIVOT / WORKER_ASSIGNMENT labels.
 */
export function normalizePhaseStatusForBadge(status: string): string {
  const s = (status ?? '').toLowerCase()
  if (s === 'evidence_uploaded' || s === 'under_review') return 'in_progress'
  if (s === 'validated') return 'completed'
  return status
}
