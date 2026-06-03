'use client'

import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'

// Todas as classes usam tokens CSS do tema (globals.css) para funcionar
// corretamente no dark mode. Evitar classes Tailwind com cores fixas (bg-slate-*,
// bg-blue-50, etc.) — essas são valores absolutos e ficam "estouradas" no dark.
const statusConfig: Record<string, { className: string }> = {
  draft:           { className: 'bg-surface-hover text-text-secondary' },
  sent:            { className: 'bg-info-muted text-info' },
  paid:            { className: 'bg-success-muted text-success font-semibold' },
  overdue:         { className: 'bg-error-muted text-error' },
  cancelled:       { className: 'bg-surface-hover text-text-muted' },
  matched:         { className: 'bg-info-muted text-info' },
  contract_signed: { className: 'bg-info-muted text-info' },
  active_escrow:   { className: 'bg-info-muted text-info' },
  in_execution:    { className: 'bg-success-muted text-success font-semibold' },
  closing:         { className: 'bg-warning-muted text-warning' },
  closed:          { className: 'bg-surface-hover text-text-secondary' },
  rejected:        { className: 'bg-error-muted text-error' },
  pending:         { className: 'bg-surface-hover text-text-muted' },
  in_progress:     { className: 'bg-info-muted text-info' },
  completed:       { className: 'bg-success-muted text-success font-semibold' },
  available:       { className: 'bg-success-muted text-success' },
  occupied:        { className: 'bg-warning-muted text-warning' },
  inactive:        { className: 'bg-surface-hover text-text-muted' },
  held:            { className: 'bg-info-muted text-info' },
  released:        { className: 'bg-success-muted text-success' },
  refunded:        { className: 'bg-error-muted text-error' },
  report_full:            { className: 'bg-info-muted text-info' },
  report_daily_log:       { className: 'bg-success-muted text-success' },
  report_phase_summary:   { className: 'bg-info-muted text-info' },
  report_payment_summary: { className: 'bg-success-muted text-success' },
}

const BADGE_KEYS = [
  'draft', 'sent', 'paid', 'overdue', 'cancelled',
  'matched', 'contract_signed', 'active_escrow', 'in_execution',
  'closing', 'closed', 'rejected', 'pending', 'in_progress', 'completed', 'available',
  'occupied', 'inactive', 'held', 'released', 'refunded',
  'report_full', 'report_daily_log', 'report_phase_summary', 'report_payment_summary',
] as const

function isBadgeKey(status: string): status is (typeof BADGE_KEYS)[number] {
  return (BADGE_KEYS as readonly string[]).includes(status)
}

interface BadgeProps {
  status: string
  className?: string
}

export function Badge({ status, className }: BadgeProps) {
  const t = useTranslations('badge')
  const config = statusConfig[status] ?? { className: 'bg-slate-100 text-slate-500' }
  const label = isBadgeKey(status) ? t(status) : status

  return (
    <span className={cn('inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs', config.className, className)}>
      <span className="w-1.5 h-1.5 rounded-full bg-current" />
      {label}
    </span>
  )
}
