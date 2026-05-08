'use client'

import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'

const statusConfig: Record<string, { className: string }> = {
  draft:           { className: 'bg-slate-100 text-slate-600' },
  sent:            { className: 'bg-blue-50 text-blue-700' },
  paid:            { className: 'bg-success-muted text-success font-semibold' },
  overdue:         { className: 'bg-error-muted text-error' },
  cancelled:       { className: 'bg-slate-100 text-slate-500' },
  matched:         { className: 'bg-blue-50 text-blue-700' },
  contract_signed: { className: 'bg-blue-50 text-blue-700' },
  active_escrow:   { className: 'bg-info-muted text-info' },
  in_execution:    { className: 'bg-success-muted text-success font-semibold' },
  closing:         { className: 'bg-warning-muted text-warning' },
  closed:          { className: 'bg-slate-100 text-slate-600' },
  rejected:        { className: 'bg-error-muted text-error' },
  pending:         { className: 'bg-slate-100 text-slate-500' },
  in_progress:     { className: 'bg-blue-50 text-blue-700' },
  completed:       { className: 'bg-success-muted text-success font-semibold' },
  available:       { className: 'bg-success-muted text-success' },
  occupied:        { className: 'bg-warning-muted text-warning' },
  inactive:        { className: 'bg-slate-100 text-slate-500' },
  held:            { className: 'bg-info-muted text-info' },
  released:        { className: 'bg-success-muted text-success' },
  refunded:        { className: 'bg-error-muted text-error' },
  report_full: { className: 'bg-blue-50 text-blue-700' },
  report_daily_log: { className: 'bg-green-50 text-green-700' },
  report_phase_summary: { className: 'bg-purple-50 text-purple-700' },
  report_payment_summary: { className: 'bg-emerald-50 text-emerald-700' },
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
