'use client'

import { usePathname } from '@/i18n/navigation'
import { Link } from '@/i18n/navigation'
import { ChevronDown } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { isNavItemActive } from '@/lib/navigation/is-nav-item-active'
import { useNavSectionState } from '@/lib/navigation/useNavSectionState'
import { DASHBOARD_NAV_SECTIONS } from './dashboard-nav'

export type DashboardNavLinksProps = {
  onNavigate?: () => void
  className?: string
}

export function DashboardNavLinks({ onNavigate, className }: DashboardNavLinksProps) {
  const pathname = usePathname()
  const t = useTranslations('nav')
  const { isOpen: isSectionOpen, toggle: toggleSection } = useNavSectionState()

  return (
    <nav
      aria-label={t('mainNav')}
      className={cn('flex-1 overflow-y-auto px-3 py-4 space-y-5', className)}
    >
      {DASHBOARD_NAV_SECTIONS.map((section, i) => {
        const sectionKey = section.labelKey ?? `section-${i}`
        const hasActive = section.items.some((item) => isNavItemActive(item.href, pathname))
        const open = !section.label || hasActive || isSectionOpen(sectionKey)
        return (
        <div key={i}>
          {section.label && (
            <button
              type="button"
              onClick={() => toggleSection(sectionKey)}
              aria-expanded={open}
              className="mb-1.5 flex w-full items-center justify-between rounded px-3 text-[10px] font-semibold uppercase tracking-widest text-sidebar-text/60 transition-colors hover:text-sidebar-fg-strong select-none"
            >
              <span>{section.labelKey ? t(section.labelKey as Parameters<typeof t>[0]) : section.label}</span>
              <ChevronDown
                className={cn('h-3 w-3 transition-transform duration-200', open ? '' : '-rotate-90')}
                strokeWidth={2}
                aria-hidden
              />
            </button>
          )}
          {open && (
          <ul className="space-y-0.5">
            {section.items.map(({ href, icon: Icon, labelKey }) => {
              const active = isNavItemActive(href, pathname)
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
          )}
        </div>
        )
      })}
    </nav>
  )
}
