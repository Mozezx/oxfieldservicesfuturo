'use client'

import { usePathname } from '@/i18n/navigation'
import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { DASHBOARD_NAV_ITEMS } from './dashboard-nav'

export type DashboardNavLinksProps = {
  collapsed?: boolean
  onNavigate?: () => void
  className?: string
}

export function DashboardNavLinks({
  collapsed = false,
  onNavigate,
  className,
}: DashboardNavLinksProps) {
  const pathname = usePathname()
  const t = useTranslations('nav')

  return (
    <nav
      aria-label={t('mainNav')}
      className={cn('flex-1 space-y-1 overflow-y-auto px-2 py-4', className)}
    >
      {DASHBOARD_NAV_ITEMS.map(({ href, icon: Icon, labelKey }) => {
        const active = pathname.startsWith(href)
        return (
          <Link
            key={href}
            href={href}
            onClick={onNavigate}
            className={cn(
              'flex items-center gap-3 px-3 py-2.5 rounded-lg transition-colors text-sm font-medium',
              active
                ? 'bg-accent/10 text-white border-l-[3px] border-accent'
                : 'text-text-secondary hover:bg-surface hover:text-white',
              collapsed && 'justify-center',
            )}
          >
            <Icon
              className={cn(
                'w-5 h-5 flex-shrink-0',
                active ? 'text-accent' : 'text-text-secondary',
              )}
              aria-hidden
            />
            {!collapsed && <span>{t(labelKey)}</span>}
          </Link>
        )
      })}
    </nav>
  )
}
