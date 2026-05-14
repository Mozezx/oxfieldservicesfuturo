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
            <p className="mb-1.5 px-3 text-[10px] font-semibold uppercase tracking-widest text-sidebar-text/60 select-none">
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
                      'mx-2 flex items-center gap-2.5 rounded-lg border-l-[3px] py-[9px] pl-[13px] pr-4 text-[13.5px] transition-colors',
                      active
                        ? 'sidebar-nav-active border-accent bg-accent-muted font-semibold text-accent'
                        : 'border-transparent font-normal text-sidebar-text hover:bg-sidebar-hover hover:text-sidebar-fg-strong',
                    )}
                  >
                    <Icon
                      strokeWidth={1.5}
                      className={cn('h-[18px] w-[18px] flex-shrink-0', active ? 'text-accent' : 'text-sidebar-text')}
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
