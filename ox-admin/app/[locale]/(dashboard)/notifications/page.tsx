'use client'

import { useLocale, useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  useMarkAllNotificationsRead,
  useMarkNotificationRead,
  useNotificationsList,
  type NotificationRow,
} from '@/lib/queries/useNotifications'
import { Link, useRouter } from '@/i18n/navigation'
import {
  Bell,
  BriefcaseBusiness,
  CheckCircle2,
  FileCheck2,
  Lock,
  Wallet,
  User,
  ClipboardList,
  ArrowRight,
  RefreshCw,
  BellOff,
  AlertCircle,
} from 'lucide-react'

// ─── Icon / color mapping per entity type ────────────────────────────────────

interface NotifStyle {
  icon: React.ElementType
  iconBg: string
  iconColor: string
  borderColor: string
  accentBar: string
}

function styleFor(entityType: string | null): NotifStyle {
  switch (entityType) {
    case 'project':
      return {
        icon: BriefcaseBusiness,
        iconBg: 'bg-blue-50',
        iconColor: 'text-blue-600',
        borderColor: 'border-blue-200',
        accentBar: 'bg-blue-500',
      }
    case 'phase':
      return {
        icon: ClipboardList,
        iconBg: 'bg-emerald-50',
        iconColor: 'text-emerald-600',
        borderColor: 'border-emerald-200',
        accentBar: 'bg-emerald-500',
      }
    case 'contract':
      return {
        icon: FileCheck2,
        iconBg: 'bg-violet-50',
        iconColor: 'text-violet-600',
        borderColor: 'border-violet-200',
        accentBar: 'bg-violet-500',
      }
    case 'escrow':
      return {
        icon: Lock,
        iconBg: 'bg-amber-50',
        iconColor: 'text-amber-600',
        borderColor: 'border-amber-200',
        accentBar: 'bg-amber-500',
      }
    case 'payment':
      return {
        icon: Wallet,
        iconBg: 'bg-green-50',
        iconColor: 'text-green-600',
        borderColor: 'border-green-200',
        accentBar: 'bg-green-500',
      }
    case 'worker':
      return {
        icon: User,
        iconBg: 'bg-indigo-50',
        iconColor: 'text-indigo-600',
        borderColor: 'border-indigo-200',
        accentBar: 'bg-indigo-500',
      }
    default:
      return {
        icon: Bell,
        iconBg: 'bg-slate-100',
        iconColor: 'text-slate-500',
        borderColor: 'border-border',
        accentBar: 'bg-slate-400',
      }
  }
}

// ─── Date helpers ─────────────────────────────────────────────────────────────

function groupKey(iso: string): 'today' | 'yesterday' | 'older' {
  const d = new Date(iso)
  const now = new Date()
  const diffDays = Math.floor((now.getTime() - d.getTime()) / 86_400_000)
  if (diffDays === 0) return 'today'
  if (diffDays === 1) return 'yesterday'
  return 'older'
}

function relativeTime(iso: string, locale: string): string {
  const d = new Date(iso)
  const diffMs = Date.now() - d.getTime()
  const diffMins = Math.floor(diffMs / 60_000)
  if (diffMins < 1) return 'agora'
  if (diffMins < 60) return `há ${diffMins} min`
  const diffH = Math.floor(diffMins / 60)
  if (diffH < 24) return `há ${diffH}h`
  try {
    return d.toLocaleDateString(
      locale === 'pt' ? 'pt-BR' : locale === 'nl' ? 'nl-NL' : locale === 'es' ? 'es-ES' : 'en-US',
      { day: 'numeric', month: 'short' },
    )
  } catch {
    return iso
  }
}

// ─── Single notification card ─────────────────────────────────────────────────

function NotifCard({
  n,
  href,
  onRead,
}: {
  n: NotificationRow
  href: string | null
  onRead: () => void
}) {
  const t = useTranslations('notifications')
  const locale = useLocale()
  const unread = !n.readAt
  const s = styleFor(n.entityType)
  const Icon = s.icon

  return (
    <li
      className={`group relative flex w-full gap-4 rounded-xl border bg-surface px-4 py-4 shadow-sm transition-all hover:shadow-md ${
        unread ? s.borderColor : 'border-border'
      }`}
    >
      {/* Left accent bar for unread */}
      {unread && (
        <div className={`absolute left-0 top-3 bottom-3 w-1 rounded-full ${s.accentBar}`} />
      )}

      {/* Icon */}
      <div className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${s.iconBg} ${unread ? '' : 'opacity-50'}`}>
        <Icon className={`w-5 h-5 ${s.iconColor}`} />
      </div>

      {/* Content */}
      <button
        type="button"
        className="flex-1 text-left min-w-0"
        onClick={() => {
          if (unread) onRead()
          if (href) window.location.href = href
        }}
      >
        <div className="flex items-start justify-between gap-3">
          <p className={`font-semibold text-sm leading-snug ${unread ? 'text-text-primary' : 'text-text-secondary'}`}>
            {n.title}
          </p>
          <div className="flex items-center gap-2 shrink-0">
            <span className="text-xs text-text-disabled whitespace-nowrap">
              {relativeTime(n.createdAt, locale)}
            </span>
            {unread && (
              <span className="h-2 w-2 rounded-full bg-accent shrink-0" />
            )}
          </div>
        </div>

        <p className="mt-1 text-sm text-text-secondary leading-relaxed">{n.body}</p>

        {href && (
          <span className="mt-2 inline-flex items-center gap-1 text-xs text-accent font-medium group-hover:underline">
            {t('openDetail')} <ArrowRight className="w-3 h-3" />
          </span>
        )}
      </button>
    </li>
  )
}

// ─── Group label ──────────────────────────────────────────────────────────────

function GroupLabel({ label }: { label: string }) {
  return (
    <div className="flex items-center gap-3 py-1">
      <span className="text-xs font-semibold uppercase tracking-widest text-text-disabled">{label}</span>
      <div className="flex-1 h-px bg-border" />
    </div>
  )
}

// ─── Page ─────────────────────────────────────────────────────────────────────

function hrefFor(n: NotificationRow): string | null {
  switch (n.entityType) {
    case 'project':
      return n.entityId ? `/projects/${n.entityId}` : null
    case 'phase': {
      const pid = n.data?.projectId
      return typeof pid === 'string' ? `/projects/${pid}` : null
    }
    case 'contract':
    case 'escrow':
    case 'payment':
      return '/payments'
    case 'worker':
      return n.entityId ? `/workers/${n.entityId}` : null
    default:
      return null
  }
}

export default function NotificationsPage() {
  const t = useTranslations('notifications')
  const { data, isLoading, error, refetch } = useNotificationsList()
  const markRead = useMarkNotificationRead()
  const markAll = useMarkAllNotificationsRead()

  const items = data?.items ?? []
  const unreadCount = items.filter((n) => !n.readAt).length

  // Group by date
  const groups: Record<'today' | 'yesterday' | 'older', NotificationRow[]> = {
    today: [],
    yesterday: [],
    older: [],
  }
  for (const n of items) {
    groups[groupKey(n.createdAt)].push(n)
  }

  const groupLabels: Record<string, string> = {
    today: t('groupToday'),
    yesterday: t('groupYesterday'),
    older: t('groupOlder'),
  }

  return (
    <div className="flex flex-col min-h-full">
      <Header title={t('title')} />
      <div className="p-6 space-y-6 w-full">

        {/* Hero banner */}
        <div className="rounded-xl bg-sidebar-bg px-6 py-5 flex items-center justify-between gap-4">
          <div className="flex items-center gap-4">
            <div className="relative">
              <div className="w-12 h-12 rounded-xl bg-accent flex items-center justify-center">
                <Bell className="w-6 h-6 text-white" />
              </div>
              {unreadCount > 0 && (
                <span className="absolute -top-1.5 -right-1.5 min-w-[20px] h-5 rounded-full bg-red-500 text-white text-[10px] font-bold flex items-center justify-center px-1">
                  {unreadCount > 99 ? '99+' : unreadCount}
                </span>
              )}
            </div>
            <div>
              <h1 className="text-white font-bold text-lg">{t('pageTitle')}</h1>
              <p className="text-sidebar-text text-sm">
                {unreadCount > 0
                  ? t('unreadSummary', { count: unreadCount })
                  : t('allRead')}
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={() => markAll.mutate()}
            disabled={markAll.isPending || unreadCount === 0}
            className="rounded-lg bg-accent px-4 py-2 text-sm font-semibold text-white hover:bg-accent-hover transition-colors disabled:opacity-40 shadow-sm shrink-0"
          >
            {t('markAll')}
          </button>
        </div>

        {/* Content */}
        {isLoading ? (
          <div className="space-y-3">
            {[1, 2, 3, 4, 5].map((i) => (
              <div key={i} className="flex gap-4 rounded-xl border border-border bg-surface px-4 py-4">
                <Skeleton className="w-10 h-10 rounded-xl shrink-0" />
                <div className="flex-1 space-y-2">
                  <Skeleton className="h-4 w-48" />
                  <Skeleton className="h-3 w-full" />
                  <Skeleton className="h-3 w-3/4" />
                </div>
              </div>
            ))}
          </div>
        ) : error ? (
          <div className="flex flex-col items-center justify-center py-16 text-center">
            <div className="w-14 h-14 rounded-full bg-error-muted flex items-center justify-center mb-4">
              <AlertCircle className="w-7 h-7 text-error" />
            </div>
            <p className="text-text-primary font-semibold">{t('error')}</p>
            <button
              type="button"
              onClick={() => refetch()}
              className="mt-3 inline-flex items-center gap-2 text-sm text-accent hover:underline"
            >
              <RefreshCw className="w-4 h-4" /> {t('refresh')}
            </button>
          </div>
        ) : items.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-20 text-center">
            <div className="w-16 h-16 rounded-full bg-surface-hover flex items-center justify-center mb-4">
              <BellOff className="w-8 h-8 text-text-disabled" />
            </div>
            <p className="text-text-primary font-semibold text-lg">{t('empty')}</p>
            <p className="text-text-secondary text-sm mt-1">{t('emptyHint')}</p>
          </div>
        ) : (
          <div className="space-y-6">
            {(['today', 'yesterday', 'older'] as const).map((key) => {
              const group = groups[key]
              if (group.length === 0) return null
              return (
                <section key={key}>
                  <GroupLabel label={groupLabels[key]} />
                  <ul className="mt-3 w-full space-y-2">
                    {group.map((n) => (
                      <NotifCard
                        key={n.id}
                        n={n}
                        href={hrefFor(n)}
                        onRead={() => markRead.mutate(n.id)}
                      />
                    ))}
                  </ul>
                </section>
              )
            })}

            <button
              type="button"
              onClick={() => refetch()}
              className="flex items-center gap-1.5 text-sm text-text-secondary hover:text-text-primary transition-colors"
            >
              <RefreshCw className="w-3.5 h-3.5" /> {t('refresh')}
            </button>
          </div>
        )}
      </div>
    </div>
  )
}
