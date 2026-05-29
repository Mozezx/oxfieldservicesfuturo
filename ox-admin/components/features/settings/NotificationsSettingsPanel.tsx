'use client'

import { ArrowRight, Bell } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Card } from '@/components/ui/Card'
import { useUnreadNotificationsCount } from '@/lib/queries/useNotifications'

export function NotificationsSettingsPanel() {
  const t = useTranslations('settings')
  const tNav = useTranslations('nav')
  const { data: unread = 0 } = useUnreadNotificationsCount()

  return (
    <Card className="p-6">
      <h2 className="text-base font-semibold text-text-primary">{t('notificationsTitle')}</h2>
      <p className="mt-1 text-sm text-text-secondary">{t('notificationsSubtitle')}</p>

      <Link
        href="/notifications"
        className="mt-5 flex items-center gap-4 rounded-lg border border-border bg-surface-hover/40 px-4 py-4 transition-colors hover:border-accent/30 hover:bg-accent/5"
      >
        <div className="relative flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-accent/10">
          <Bell className="h-5 w-5 text-accent" aria-hidden />
          {unread > 0 ? (
            <span className="absolute -right-0.5 -top-0.5 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-error px-1 text-[10px] font-bold text-white">
              {unread > 99 ? '99+' : unread}
            </span>
          ) : null}
        </div>
        <div className="min-w-0 flex-1">
          <p className="text-sm font-medium text-text-primary">{tNav('notifications')}</p>
          <p className="text-xs text-text-secondary">
            {unread > 0
              ? t('notificationsUnread', { count: unread })
              : t('notificationsAllRead')}
          </p>
        </div>
        <ArrowRight className="h-4 w-4 shrink-0 text-text-muted" aria-hidden />
      </Link>
    </Card>
  )
}
