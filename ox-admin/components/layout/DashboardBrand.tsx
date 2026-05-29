'use client'

import { ChevronRight } from 'lucide-react'
import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'

type DashboardBrandProps = {
  className?: string
  collapsed?: boolean
  onNavigate?: () => void
  /** When collapsed, hover on logo shows expand control */
  onExpand?: () => void
}

export function DashboardBrand({
  className,
  collapsed = false,
  onNavigate,
  onExpand,
}: DashboardBrandProps) {
  const t = useTranslations('nav')

  if (collapsed && onExpand) {
    return (
      <div className={cn('group relative flex h-10 w-10 items-center justify-center', className)}>
        <Link
          href="/"
          onClick={onNavigate}
          aria-label={t('brand')}
          className="flex items-center justify-center transition-opacity group-hover:pointer-events-none group-hover:opacity-0"
        >
          <img
            src="/logo-02.png"
            alt=""
            width={32}
            height={32}
            className="h-8 w-8 object-contain"
          />
        </Link>
        <button
          type="button"
          onClick={onExpand}
          aria-label="Expandir menu de navegação"
          className="absolute inset-0 flex items-center justify-center rounded-md text-sidebar-text/70 opacity-0 transition-opacity hover:bg-sidebar-hover hover:text-sidebar-fg-strong group-hover:opacity-100"
        >
          <ChevronRight className="h-4 w-4" strokeWidth={1.5} aria-hidden />
        </button>
      </div>
    )
  }

  return (
    <Link
      href="/"
      onClick={onNavigate}
      aria-label={t('brand')}
      className={cn('flex min-w-0 items-center gap-2', className)}
    >
      <img
        src="/logo-02.png"
        alt=""
        width={32}
        height={32}
        className="h-8 w-8 shrink-0 object-contain"
      />
      {!collapsed && (
        <span className="truncate text-[11.5px] font-medium text-sidebar-text">{t('brandShort')}</span>
      )}
    </Link>
  )
}
