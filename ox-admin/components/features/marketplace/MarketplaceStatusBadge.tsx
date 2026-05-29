import { cn } from '@/lib/utils/cn'

const STATUS_CLASSES: Record<string, string> = {
  // Supplier statuses
  PENDING:         'bg-warning-muted text-warning',
  APPROVED:        'bg-success-muted text-success',
  REJECTED:        'bg-error-muted text-error',
  SUSPENDED:       'bg-surface-hover text-text-secondary',
  // Order statuses
  PENDING_PAYMENT: 'bg-surface-hover text-text-secondary',
  PAID:            'bg-info-muted text-info',
  CONFIRMED:       'bg-info-muted text-info',
  PREPARING:       'bg-warning-muted text-warning',
  DISPATCHED:      'bg-accent/10 text-accent',
  DELIVERED:       'bg-success-muted text-success',
  CANCELLED:       'bg-error-muted text-error',
  REFUNDED:        'bg-surface-hover text-text-secondary',
}

interface MarketplaceStatusBadgeProps {
  status: string
  label?: string
  className?: string
}

export function MarketplaceStatusBadge({ status, label, className }: MarketplaceStatusBadgeProps) {
  const classes = STATUS_CLASSES[status] ?? 'bg-surface-hover text-text-secondary'
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium',
        classes,
        className,
      )}
    >
      <span className="w-1.5 h-1.5 rounded-full bg-current shrink-0" aria-hidden />
      {label ?? status}
    </span>
  )
}
