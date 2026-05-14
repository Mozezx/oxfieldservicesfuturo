'use client'

import { Bell, Menu, User } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { LanguageSwitcher } from '@/components/layout/LanguageSwitcher'
import { ThemeToggleButton } from '@/components/layout/ThemeToggleButton'
import { useUnreadNotificationsCount } from '@/lib/queries/useNotifications'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { useMobileNavOptional } from '@/components/layout/MobileNavContext'

interface HeaderProps {
  title: string
}

export function Header({ title }: HeaderProps) {
  const t = useTranslations('header')
  const tNav = useTranslations('nav')
  const tRoles = useTranslations('roles')
  const mobileNav = useMobileNavOptional()
  const { data: unread = 0 } = useUnreadNotificationsCount()
  const { data: me } = useAuthMe()

  const roleLabel = (role: string) => {
    if (role === 'admin' || role === 'client' || role === 'worker') {
      return tRoles(role)
    }
    return role
  }

  return (
    <header className="header-topbar relative z-20 flex h-16 shrink-0 items-center justify-between gap-2 border-b border-border bg-topbar-bg px-4 sm:px-6">
      <div className="flex min-w-0 flex-1 items-center gap-2 sm:gap-3">
        {mobileNav ? (
          <button
            type="button"
            onClick={mobileNav.open}
            className="inline-flex min-h-10 min-w-10 shrink-0 items-center justify-center rounded-md p-2 text-text-secondary transition-colors hover:bg-surface-hover hover:text-text-primary focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent md:hidden"
            aria-label={tNav('openMenu')}
          >
            <Menu className="h-6 w-6" aria-hidden />
          </button>
        ) : null}
        <h1 className="truncate text-base font-semibold text-text-primary sm:text-lg">{title}</h1>
      </div>
      <div className="flex shrink-0 items-center gap-3">
        <ThemeToggleButton />
        <LanguageSwitcher />
        <Link
          href="/notifications"
          prefetch
          className="relative inline-flex min-h-9 min-w-9 items-center justify-center rounded-md p-2 text-text-secondary transition-colors hover:bg-surface-hover hover:text-text-primary focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent"
          aria-label={t('notificationsAria')}
          title={t('notificationsTitle')}
        >
          <Bell className="pointer-events-none h-5 w-5" aria-hidden />
          {unread > 0 ? (
            <span className="pointer-events-none absolute -right-0.5 -top-0.5 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-error px-1 text-[10px] font-bold text-white">
              {unread > 99 ? '99+' : unread}
            </span>
          ) : null}
        </Link>
        <div className="flex items-center gap-2.5 max-sm:hidden">
          <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-accent/10">
            <User className="h-4 w-4 text-accent" aria-hidden />
          </div>
          <div className="flex flex-col leading-tight">
            <span className="max-w-[160px] truncate text-sm font-medium text-text-primary">
              {me?.name ?? '—'}
            </span>
            <span className="text-xs text-text-secondary">
              {me?.role ? roleLabel(me.role) : '—'}
            </span>
          </div>
        </div>
        <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-accent/10 sm:hidden">
          <User className="h-4 w-4 text-accent" aria-hidden />
        </div>
      </div>
    </header>
  )
}
