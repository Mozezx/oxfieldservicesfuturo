'use client'

import { User } from 'lucide-react'
import { useTranslations } from 'next-intl'
import { Card } from '@/components/ui/Card'
import { useAuthMe } from '@/lib/queries/useAuthMe'

export function AccountSettingsPanel() {
  const t = useTranslations('settings')
  const tRoles = useTranslations('roles')
  const { data: me, isLoading } = useAuthMe()

  const initials =
    me?.name
      ?.split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((p) => p[0]?.toUpperCase() ?? '')
      .join('') || '—'

  const roleLabel = (role: string) => {
    if (role === 'admin' || role === 'client' || role === 'worker') {
      return tRoles(role)
    }
    return role
  }

  return (
    <Card className="p-6">
      <h2 className="text-base font-semibold text-text-primary">{t('accountTitle')}</h2>
      <p className="mt-1 text-sm text-text-secondary">{t('accountSubtitle')}</p>

      <div className="mt-6 flex items-center gap-4">
        <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-full bg-accent/10">
          {isLoading ? (
            <div className="h-6 w-6 animate-pulse rounded-full bg-surface-hover" />
          ) : (
            <span className="text-lg font-bold text-accent">{initials}</span>
          )}
        </div>
        <div className="min-w-0 flex-1">
          <p className="truncate text-lg font-semibold text-text-primary">
            {isLoading ? t('loading') : (me?.name ?? '—')}
          </p>
          <p className="truncate text-sm text-text-secondary">
            {isLoading ? '…' : (me?.email ?? '—')}
          </p>
          <p className="mt-1 inline-flex items-center gap-1.5 text-xs text-text-muted">
            <User className="h-3.5 w-3.5" aria-hidden />
            {isLoading ? '…' : me?.role ? roleLabel(me.role) : '—'}
          </p>
        </div>
      </div>
    </Card>
  )
}
