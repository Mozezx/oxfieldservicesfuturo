'use client'

import { useEffect, useState } from 'react'
import { Link, usePathname } from '@/i18n/navigation'
import { ChevronLeft, ChevronDown, LogOut } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { isNavItemActive } from '@/lib/navigation/is-nav-item-active'
import { useNavSectionState } from '@/lib/navigation/useNavSectionState'
import { signOut } from '@/lib/auth'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { usePrefetchDashboardNav } from '@/lib/navigation/prefetch-dashboard-route'
import { DASHBOARD_NAV_SECTIONS } from './dashboard-nav'
import { DashboardBrand } from './DashboardBrand'

const SIDEBAR_WIDTH_EXPANDED = 240
const SIDEBAR_WIDTH_COLLAPSED = 64
const COLLAPSED_STORAGE_KEY = 'ox-admin-nav-sidebar-collapsed'

export function Sidebar() {
  const prefetchNav = usePrefetchDashboardNav()
  const t = useTranslations('nav')
  const tRoles = useTranslations('roles')
  const pathname = usePathname()
  const { data: me } = useAuthMe()
  const { isOpen: isSectionOpen, toggle: toggleSection } = useNavSectionState()
  const [collapsed, setCollapsed] = useState(false)
  const [navCollapsed, setNavCollapsed] = useState(false)
  const [hydrated, setHydrated] = useState(false)

  useEffect(() => {
    setHydrated(true)
    try {
      const stored = localStorage.getItem(COLLAPSED_STORAGE_KEY) === 'true'
      setCollapsed(stored)
      setNavCollapsed(stored)
    } catch {
      /* ignore */
    }
  }, [])

  // Delay icon layout change until the sidebar width transition finishes (200ms).
  // On expand, switch immediately so the label reappears as the sidebar opens.
  useEffect(() => {
    if (!hydrated) return
    if (collapsed) {
      const t = setTimeout(() => setNavCollapsed(true), 200)
      return () => clearTimeout(t)
    } else {
      setNavCollapsed(false)
    }
  }, [collapsed, hydrated])

  function toggleCollapsed() {
    setCollapsed((prev) => {
      const next = !prev
      try {
        localStorage.setItem(COLLAPSED_STORAGE_KEY, String(next))
      } catch {
        /* ignore */
      }
      return next
    })
  }

  const initials =
    me?.name
      ?.split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((p) => p[0]?.toUpperCase() ?? '')
      .join('') || '—'

  return (
    <aside
      className={cn(
        'sidebar-shell relative hidden h-screen shrink-0 flex-col overflow-hidden bg-sidebar-bg transition-[width] duration-200 ease-in-out md:flex',
        hydrated && collapsed ? 'w-16' : 'w-[240px]',
      )}
      style={{
        width: hydrated && collapsed ? SIDEBAR_WIDTH_COLLAPSED : SIDEBAR_WIDTH_EXPANDED,
      }}
      suppressHydrationWarning
    >
      {/* Right-edge bearing — darker, rounded ends */}
      <div className="pointer-events-none absolute inset-y-5 right-0 w-[2px] rounded-full bg-white/10" />
      {/* Logo + collapse */}
      <div
        className={cn(
          'flex h-[64px] shrink-0 items-center border-b border-sidebar-border',
          collapsed ? 'justify-center px-2' : 'justify-between pl-4 pr-1.5',
        )}
      >
        <DashboardBrand
          collapsed={collapsed}
          onExpand={collapsed ? toggleCollapsed : undefined}
          className={collapsed ? undefined : 'min-w-0 flex-1'}
        />
        {!collapsed && (
          <button
            type="button"
            aria-expanded
            aria-label="Recolher menu de navegação"
            onClick={toggleCollapsed}
            className="flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-sidebar-text/55 transition-colors hover:bg-sidebar-hover hover:text-sidebar-fg-strong"
          >
            <ChevronLeft className="h-4 w-4" strokeWidth={1.5} aria-hidden />
          </button>
        )}
      </div>

      {/* Nav sections */}
      <nav
        aria-label={t('mainNav')}
        className={cn('flex-1 overflow-y-auto py-4 [direction:rtl]', navCollapsed ? 'px-1.5 space-y-3' : 'space-y-5 px-3')}
      >
        {DASHBOARD_NAV_SECTIONS.map((section, i) => {
          const sectionKey = section.labelKey ?? `section-${i}`
          const collapsible = !!section.label && !navCollapsed
          // Force-open the section that contains the current route so the active
          // item is never hidden behind a collapsed header.
          const hasActive = section.items.some((item) => isNavItemActive(item.href, pathname))
          const open = !collapsible || hasActive || isSectionOpen(sectionKey)
          return (
          <div key={i} className="[direction:ltr]">
            {section.label && !navCollapsed && (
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
                const label = t(labelKey)
                const active = isNavItemActive(href, pathname)
                return (
                  <li key={href}>
                    <Link
                      href={href}
                      title={navCollapsed ? label : undefined}
                      onMouseEnter={() => prefetchNav(href)}
                      className={cn(
                        'flex items-center rounded-lg border-l-[3px] py-[9px] text-[13.5px] transition-colors',
                        navCollapsed
                          ? 'mx-auto w-10 justify-center border-l-0 px-0'
                          : 'mx-2 gap-2.5 pl-[13px] pr-4',
                        active
                          ? 'sidebar-nav-active border-accent bg-accent-muted font-semibold text-accent'
                          : 'border-transparent font-normal text-sidebar-text hover:bg-sidebar-hover hover:text-sidebar-fg-strong',
                      )}
                    >
                      <Icon
                        strokeWidth={1.5}
                        className={cn(
                          'h-[18px] w-[18px] flex-shrink-0',
                          active ? 'text-accent' : 'text-sidebar-text',
                        )}
                        aria-hidden
                      />
                      <span
                        className={cn(
                          'overflow-hidden whitespace-nowrap transition-all duration-200',
                          collapsed ? 'max-w-0 opacity-0' : 'max-w-[200px] opacity-100',
                          navCollapsed && 'sr-only',
                        )}
                      >
                        {label}
                      </span>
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

      {/* User footer */}
      <div className={cn('shrink-0 border-t border-sidebar-border', navCollapsed ? 'p-2' : 'p-3 pt-3.5')}>
        <div
          className={cn(
            'flex items-center rounded-md',
            navCollapsed ? 'justify-center py-1' : 'mb-1 gap-2.5 px-1 py-1',
          )}
          title={navCollapsed ? me?.name : undefined}
        >
          <div className="sidebar-user-avatar flex h-[34px] w-[34px] shrink-0 items-center justify-center rounded-full border border-sidebar-border bg-gradient-to-br from-[#1A6199] to-[#0F4C81] text-[12px] font-bold text-sidebar-fg-strong">
            {initials}
          </div>
          {!navCollapsed && (
            <div className="min-w-0 flex-1">
              <p className="truncate text-[13px] font-semibold text-sidebar-fg-strong">{me?.name ?? '—'}</p>
              <p className="truncate text-[11px] text-sidebar-text">
                {me?.role ? tRoles(me.role as Parameters<typeof tRoles>[0]) : '—'}
              </p>
            </div>
          )}
        </div>
        <form action={signOut}>
          <button
            type="submit"
            title={navCollapsed ? t('logout') : undefined}
            className={cn(
              'flex items-center rounded-md text-sm text-sidebar-text transition-colors hover:bg-red-500/10 hover:text-red-400',
              navCollapsed ? 'mx-auto justify-center p-2' : 'w-full gap-3 px-3 py-2',
            )}
          >
            <LogOut className="h-4 w-4 flex-shrink-0" aria-hidden />
            <span className={cn(collapsed ? 'max-w-0 overflow-hidden opacity-0' : 'max-w-[200px] opacity-100', 'whitespace-nowrap transition-all duration-200', navCollapsed && 'sr-only')}>{t('logout')}</span>
          </button>
        </form>
      </div>
    </aside>
  )
}
