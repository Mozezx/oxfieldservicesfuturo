'use client'

import { usePathname } from '@/i18n/navigation'
import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { DASHBOARD_NAV_SECTIONS } from './dashboard-nav'

export type DashboardNavLinksProps = {
  onNavigate?: () => void
  className?: string
}

export function DashboardNavLinks({ onNavigate, className }: DashboardNavLinksProps) {
  const pathname = usePathname()
  const t = useTranslations('nav')

  return (
    <nav
      aria-label={t('mainNav')}
      className={cn('flex-1 overflow-y-auto px-3 py-4 space-y-5', className)}
    >
      {DASHBOARD_NAV_SECTIONS.map((section, i) => (
        <div key={i}>
          {section.label && (
            <p className="mb-1.5 px-3 text-[10px] font-semibold uppercase tracking-widest text-sidebar-text/50 select-none">
              {section.labelKey ? t(section.labelKey as Parameters<typeof t>[0]) : section.label}
            </p>
          )}
          <ul className="space-y-0.5">
            {section.items.map(({ href, icon: Icon, labelKey }) => {
              const active = href === '/' ? pathname === '/' : pathname === href || pathname.startsWith(href + '/')
              return (
                <li key={href}>
                  <Link
                    href={href}
                    onClick={onNavigate}
                    className={cn(
                      'flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors',
                      active
                        ? 'bg-accent-muted text-accent border-l-[3px] border-accent pl-[9px]'
                        : 'text-sidebar-text hover:bg-sidebar-hover hover:text-white',
                    )}
                  >
                    <Icon
                      className={cn('h-4 w-4 flex-shrink-0', active ? 'text-accent' : 'text-sidebar-text')}
                      aria-hidden
                    />
                    <span>{t(labelKey)}</span>
                  </Link>
                </li>
              )
            })}
          </ul>
        </div>
      ))}
    </nav>
  )
}
