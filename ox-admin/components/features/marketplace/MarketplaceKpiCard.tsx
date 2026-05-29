'use client'

import { motion } from 'framer-motion'
import { type LucideIcon } from 'lucide-react'
import { cn } from '@/lib/utils/cn'
import { Skeleton } from '@/components/ui/Skeleton'

interface MarketplaceKpiCardProps {
  label: string
  value: string | number | null
  icon: LucideIcon
  iconBg: string
  iconColor: string
  isLoading?: boolean
  highlight?: boolean
  subLabel?: string
  delay?: number
}

export function MarketplaceKpiCard({
  label,
  value,
  icon: Icon,
  iconBg,
  iconColor,
  isLoading,
  highlight,
  subLabel,
  delay = 0,
}: MarketplaceKpiCardProps) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 12 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.35, delay }}
      className={cn(
        'flex h-full flex-col bg-surface rounded-card border border-border shadow-sm p-4',
        highlight && 'border-l-4 border-l-warning',
      )}
    >
      <div className="flex items-start justify-between gap-3">
        <p className="min-h-[3.75rem] flex-1 text-sm leading-snug text-text-secondary line-clamp-3">
          {label}
        </p>
        <div className={cn('flex h-10 w-10 shrink-0 items-center justify-center rounded-lg', iconBg)}>
          <Icon className={cn('h-5 w-5', iconColor)} aria-hidden />
        </div>
      </div>
      <div className="mt-3">
        {isLoading || value === null ? (
          <Skeleton className="h-7 w-20" />
        ) : (
          <p className="text-2xl font-bold leading-none text-text-primary tabular-nums">{value}</p>
        )}
        {subLabel && !isLoading && (
          <p className="text-xs text-text-muted mt-1">{subLabel}</p>
        )}
      </div>
    </motion.div>
  )
}
