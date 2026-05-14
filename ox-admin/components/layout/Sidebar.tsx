'use client'

import { Link, usePathname } from '@/i18n/navigation'
import { LogOut } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { signOut } from '@/lib/auth'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { usePrefetchDashboardNav } from '@/lib/navigation/prefetch-dashboard-route'
import { DASHBOARD_NAV_SECTIONS } from './dashboard-nav'
import { DashboardBrand } from './DashboardBrand'

export function Sidebar() {
  const prefetchNav = usePrefetchDashboardNav()
  const t = useTranslations('nav')
  const tRoles = useTranslations('roles')
  const pathname = usePathname()
  const { data: me } = useAuthMe()

  const initials =
    me?.name
      ?.split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((p) => p[0]?.toUpperCase() ?? '')
      .join('') || '—'

  return (
    <aside className="sidebar-shell hidden md:flex h-screen w-[240px] flex-shrink-0 flex-col bg-sidebar-bg border-r border-sidebar-border">
      {/* Logo */}
      <div className="flex h-[64px] shrink-0 items-center border-b border-sidebar-border px-5 py-[18px]">
        <DashboardBrand />
      </div>

      {/* Nav sections */}
      <nav aria-label={t('mainNav')} className="flex-1 overflow-y-auto px-3 py-4 space-y-5">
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
                      onMouseEnter={() => prefetchNav(href)}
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

      {/* User footer */}
      <div className="shrink-0 border-t border-sidebar-border p-3 pt-3.5">
        <div className="mb-1 flex items-center gap-2.5 rounded-md px-1 py-1">
          <div className="sidebar-user-avatar flex h-[34px] w-[34px] shrink-0 items-center justify-center rounded-full border border-sidebar-border bg-gradient-to-br from-[#1A6199] to-[#0F4C81] text-[12px] font-bold text-sidebar-fg-strong">
            {initials}
          </div>
          <div className="min-w-0 flex-1">
            <p className="truncate text-[13px] font-semibold text-sidebar-fg-strong">{me?.name ?? '—'}</p>
            <p className="truncate text-[11px] text-sidebar-text">
              {me?.role ? tRoles(me.role as Parameters<typeof tRoles>[0]) : '—'}
            </p>
          </div>
        </div>
        <form action={signOut}>
          <button
            type="submit"
            className="flex w-full items-center gap-3 rounded-md px-3 py-2 text-sm text-sidebar-text transition-colors hover:bg-red-500/10 hover:text-red-400"
          >
            <LogOut className="h-4 w-4 flex-shrink-0" aria-hidden />
            <span>{t('logout')}</span>
          </button>
        </form>
      </div>
    </aside>
  )
}
