'use client'

import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'

type DashboardBrandProps = {
  className?: string
  onNavigate?: () => void
}

export function DashboardBrand({ className, onNavigate }: DashboardBrandProps) {
  const t = useTranslations('nav')

  return (
    <Link
      href="/"
      onClick={onNavigate}
      aria-label={t('brand')}
      className={cn('flex items-center gap-1.5', className)}
    >
      <span className="sidebar-ox-wordmark text-[22px] font-extrabold tracking-tight text-sidebar-fg-strong">
        OX
      </span>
      <span
        className="sidebar-accent-dot mt-px h-[7px] w-[7px] shrink-0 rounded-full bg-accent"
        aria-hidden
      />
      <span className="ml-0.5 text-[11.5px] font-medium text-sidebar-text">{t('brandShort')}</span>
    </Link>
  )
}
