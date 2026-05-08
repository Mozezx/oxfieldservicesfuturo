'use client'

import { Link, usePathname } from '@/i18n/navigation'
import Image from 'next/image'
import { LogOut, User } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { cn } from '@/lib/utils/cn'
import { signOut } from '@/lib/auth'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { usePrefetchDashboardNav } from '@/lib/navigation/prefetch-dashboard-route'
import { DASHBOARD_NAV_SECTIONS } from './dashboard-nav'

export function Sidebar() {
  const prefetchNav = usePrefetchDashboardNav()
  const t = useTranslations('nav')
  const tRoles = useTranslations('roles')
  const pathname = usePathname()
  const { data: me } = useAuthMe()

  return (
    <aside className="hidden md:flex h-screen w-60 flex-shrink-0 flex-col bg-sidebar-bg border-r border-sidebar-border">
      {/* Logo */}
      <div className="flex h-16 shrink-0 items-center border-b border-sidebar-border px-5">
        <Link href="/" aria-label={t('brand')}>
          <Image
            src="/logo.webp"
            alt={t('brand')}
            width={130}
            height={36}
            className="h-9 w-auto object-contain"
            priority
          />
        </Link>
      </div>

      {/* Nav sections */}
      <nav aria-label={t('mainNav')} className="flex-1 overflow-y-auto px-3 py-4 space-y-5">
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
                      onMouseEnter={() => prefetchNav(href)}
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

      {/* User footer */}
      <div className="shrink-0 border-t border-sidebar-border p-3">
        <div className="mb-1 flex items-center gap-3 rounded-md px-3 py-2">
          <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-sidebar-hover">
            <User className="h-4 w-4 text-sidebar-text" aria-hidden />
          </div>
          <div className="min-w-0 flex-1">
            <p className="truncate text-sm font-medium text-white">{me?.name ?? '—'}</p>
            <p className="truncate text-xs text-sidebar-text">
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
