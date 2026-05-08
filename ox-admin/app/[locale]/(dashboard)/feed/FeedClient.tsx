'use client'

import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { useTranslations } from 'next-intl'
import { useRouter } from '@/i18n/navigation'
import { createClient, isSupabaseBrowserConfigured } from '@/lib/supabase/client'
import api from '@/lib/api'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import {
  Camera,
  CheckCircle,
  DollarSign,
  MessageSquare,
  XCircle,
  Loader2,
} from 'lucide-react'
import { cn } from '@/lib/utils/cn'

export type FeedNotificationItem = {
  id: string
  type: string
  title: string
  body: string
  entityType: string | null
  entityId: string | null
  data?: Record<string, unknown> | null
  organizationId?: string | null
  readAt: string | null
  createdAt: string
}

const TYPE_GROUPS = {
  all: null as Set<string> | null,
  photos: new Set(['phase_evidence_uploaded']),
  validations: new Set(['phase_validated', 'phase_rejected']),
  payments: new Set([
    'payment_transferred',
    'escrow_released',
    'escrow_held',
    'payment_failed',
    'escrow_refunded',
  ]),
  comments: new Set(['evidence_commented']),
} as const

type FilterKey = keyof typeof TYPE_GROUPS

function projectIdFromNotification(n: FeedNotificationItem): string | null {
  const d = n.data
  if (d && typeof d.projectId === 'string') return d.projectId
  if (n.entityType === 'project' && n.entityId) return n.entityId
  return null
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
      locale === 'pt'
        ? 'pt-BR'
        : locale === 'nl'
          ? 'nl-NL'
          : locale === 'es'
            ? 'es-ES'
            : 'en-US',
      { day: 'numeric', month: 'short' },
    )
  } catch {
    return iso
  }
}

function normalizeRealtimePayload(raw: Record<string, unknown>): FeedNotificationItem | null {
  const id = (raw.id as string) || (raw['id'] as string)
  if (!id) return null

  const get = (a: string, b?: string) => (raw[a] ?? (b ? raw[b] : undefined)) as unknown

  let data = get('data') as unknown
  if (typeof data === 'string') {
    try {
      data = JSON.parse(data) as Record<string, unknown>
    } catch {
      data = null
    }
  }

  return {
    id,
    type: String(get('type', 'type') ?? ''),
    title: String(get('title') ?? ''),
    body: String(get('body') ?? ''),
    entityType: (get('entityType', 'entity_type') as string) ?? null,
    entityId: (get('entityId', 'entity_id') as string) ?? null,
    data: (data as Record<string, unknown>) ?? null,
    organizationId: (get('organizationId', 'organization_id') as string) ?? null,
    readAt: (get('readAt', 'read_at') as string) ?? null,
    createdAt: String(get('createdAt', 'created_at') ?? new Date().toISOString()),
  }
}

function AvatarCircle({ label }: { label: string }) {
  const initials =
    label
      .split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((s) => s[0])
      .join('')
      .toUpperCase()
      .slice(0, 2) || '?'

  return (
    <div
      className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-accent/10 text-sm font-semibold text-accent"
      aria-hidden
    >
      {initials}
    </div>
  )
}

export type FeedClientProps = {
  locale: string
  initialItems: FeedNotificationItem[]
  initialNextCursor: string | null
  sinceIso: string
  organizationId: string | null
  userId: string | null
}

export function FeedClient({
  locale,
  initialItems,
  initialNextCursor,
  sinceIso,
  organizationId,
  userId,
}: FeedClientProps) {
  const t = useTranslations('feed')
  const tNav = useTranslations('nav')
  const router = useRouter()

  const badgeFor = (type: string) => {
    switch (type) {
      case 'phase_evidence_uploaded':
        return { label: t('badgePhoto'), className: 'bg-blue-100 text-blue-800', Icon: Camera }
      case 'phase_validated':
        return { label: t('badgeValidated'), className: 'bg-green-100 text-green-800', Icon: CheckCircle }
      case 'phase_rejected':
        return { label: t('badgeRejected'), className: 'bg-red-100 text-red-800', Icon: XCircle }
      case 'payment_transferred':
      case 'escrow_released':
      case 'escrow_held':
        return { label: t('badgePayment'), className: 'bg-emerald-100 text-emerald-800', Icon: DollarSign }
      case 'evidence_commented':
        return { label: t('badgeComment'), className: 'bg-gray-100 text-gray-700', Icon: MessageSquare }
      default:
        return { label: t('badgeOther'), className: 'bg-slate-100 text-slate-600', Icon: MessageSquare }
    }
  }
  const [items, setItems] = useState<FeedNotificationItem[]>(initialItems)
  const [nextCursor, setNextCursor] = useState<string | null>(initialNextCursor)
  const [loadingMore, setLoadingMore] = useState(false)
  const [filterType, setFilterType] = useState<FilterKey>('all')
  const [projectQuery, setProjectQuery] = useState('')
  const [debouncedProject, setDebouncedProject] = useState('')
  const [live, setLive] = useState(false)
  const [newArrivalIds, setNewArrivalIds] = useState<Set<string>>(new Set())
  const [pendingOffscreen, setPendingOffscreen] = useState(0)
  const listRef = useRef<HTMLDivElement>(null)
  const seenIds = useRef<Set<string>>(new Set(initialItems.map((i) => i.id)))

  useEffect(() => {
    initialItems.forEach((i) => seenIds.current.add(i.id))
  }, [initialItems])

  useEffect(() => {
    const tmr = setTimeout(() => setDebouncedProject(projectQuery), 300)
    return () => clearTimeout(tmr)
  }, [projectQuery])

  const filtered = useMemo(() => {
    const set = TYPE_GROUPS[filterType]
    let list = items
    if (set) {
      list = list.filter((n) => set.has(n.type))
    }
    const q = debouncedProject.trim().toLowerCase()
    if (q) {
      list = list.filter((n) => {
        const title = (n.data?.projectTitle as string) || ''
        return title.toLowerCase().includes(q)
      })
    }
    return list
  }, [items, filterType, debouncedProject])

  useEffect(() => {
    if (!userId) return
    if (!isSupabaseBrowserConfigured()) return

    const supabase = createClient()
    /** Fila pessoal do utilizador (alinha com GET /notifications). organizationId reservado para políticas RLS. */
    const filter = `userId=eq.${userId}`

    const channel = supabase
      .channel(`org-feed:${userId}${organizationId ? `:${organizationId}` : ''}`)
      .on(
        'postgres_changes',
        {
          event: 'INSERT',
          schema: 'public',
          table: 'Notification',
          filter,
        },
        (payload) => {
          const row = payload.new as Record<string, unknown>
          const normalized = normalizeRealtimePayload(row)
          if (!normalized) return
          const uid = (row.userId ?? row.user_id) as string | undefined
          if (uid && uid !== userId) return
          if (
            organizationId &&
            normalized.organizationId &&
            normalized.organizationId !== organizationId
          ) {
            return
          }

          if (seenIds.current.has(normalized.id)) return
          seenIds.current.add(normalized.id)

          setItems((prev) => [normalized, ...prev])
          setNewArrivalIds((prev) => new Set(prev).add(normalized.id))
          setTimeout(() => {
            setNewArrivalIds((prev) => {
              const next = new Set(prev)
              next.delete(normalized.id)
              return next
            })
          }, 2000)

          const root = listRef.current
          if (root && root.scrollTop > 80) {
            setPendingOffscreen((c) => c + 1)
          }
        },
      )
      .subscribe((status) => {
        if (status === 'SUBSCRIBED') setLive(true)
        else if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT' || status === 'CLOSED') {
          setLive(false)
        }
      })

    return () => {
      void supabase.removeChannel(channel)
    }
  }, [userId, organizationId])

  const loadMore = useCallback(async () => {
    if (!nextCursor || loadingMore) return
    setLoadingMore(true)
    try {
      const { data } = await api.get<{ items: FeedNotificationItem[]; nextCursor: string | null }>(
        '/notifications',
        {
          params: { limit: 20, since: sinceIso, cursor: nextCursor },
        },
      )
      const fresh = data.items.filter((i) => !seenIds.current.has(i.id))
      fresh.forEach((i) => seenIds.current.add(i.id))
      setItems((prev) => [...prev, ...fresh])
      setNextCursor(data.nextCursor)
    } finally {
      setLoadingMore(false)
    }
  }, [nextCursor, loadingMore, sinceIso])

  const scrollToTop = () => {
    listRef.current?.scrollTo({ top: 0, behavior: 'smooth' })
    setPendingOffscreen(0)
  }

  return (
    <>
      <Header title={tNav('feed')} />
      <div className="flex h-[calc(100vh-4rem)] flex-col bg-content-bg md:h-auto md:min-h-[calc(100vh-4rem)]">
        <div className="border-b border-border bg-surface px-4 py-4 shadow-sm md:px-6">
          <div className="flex flex-col gap-3 md:flex-row md:items-center md:justify-between">
            <div>
              <h1 className="text-2xl font-semibold text-text-primary">{t('title')}</h1>
              <p className="mt-0.5 text-sm text-text-secondary">{t('subtitle')}</p>
            </div>
            <div className="flex items-center gap-2">
              <span
                className={cn(
                  'inline-flex h-2 w-2 rounded-full',
                  live ? 'animate-pulse bg-green-500' : 'bg-red-500',
                )}
                aria-hidden
              />
              <span
                className={cn(
                  'text-sm',
                  live ? 'text-green-600' : 'text-red-600',
                )}
              >
                {live ? t('live') : t('reconnecting')}
              </span>
            </div>
          </div>

          <div className="mt-4 flex flex-col gap-3 sm:flex-row sm:items-center">
            <label className="flex items-center gap-2 text-sm text-text-secondary">
              <span className="whitespace-nowrap">{t('filterType')}</span>
              <select
                value={filterType}
                onChange={(e) => setFilterType(e.target.value as FilterKey)}
                className="rounded-md border border-border bg-white px-3 py-2 text-sm text-text-primary shadow-sm focus:border-accent focus:outline-none focus:ring-1 focus:ring-accent"
              >
                <option value="all">{t('filterAll')}</option>
                <option value="photos">{t('filterPhotos')}</option>
                <option value="validations">{t('filterValidations')}</option>
                <option value="payments">{t('filterPayments')}</option>
                <option value="comments">{t('filterComments')}</option>
              </select>
            </label>
            <Input
              type="search"
              placeholder={t('searchProject')}
              value={projectQuery}
              onChange={(e) => setProjectQuery(e.target.value)}
              className="max-w-md"
            />
          </div>
        </div>

        {pendingOffscreen > 0 ? (
          <div className="sticky top-0 z-10 flex justify-center px-4 py-2">
            <Button variant="secondary" size="sm" onClick={scrollToTop}>
              {t('newEventsBanner', { count: pendingOffscreen })}
            </Button>
          </div>
        ) : null}

        <div ref={listRef} className="flex-1 overflow-y-auto px-4 py-4 md:px-6">
          <div className="mx-auto flex max-w-3xl flex-col gap-3">
            {filtered.length === 0 ? (
              <Card className="p-8 text-center text-text-secondary">{t('empty')}</Card>
            ) : (
              filtered.map((n) => {
                const pid = projectIdFromNotification(n)
                const { label, className, Icon } = badgeFor(n.type)
                const phaseName = (n.data?.phaseName as string) || '—'
                const projectTitle = (n.data?.projectTitle as string) || '—'
                const workerName = (n.data?.workerName as string) || t('workerFallback')
                const previewUrl = (n.data?.previewUrl as string) || null
                const nameForAvatar = workerName !== t('workerFallback') ? workerName : n.title

                return (
                  <Card
                    key={n.id}
                    padding={false}
                    role="button"
                    tabIndex={0}
                    onClick={() => pid && router.push(`/projects/${pid}`)}
                    onKeyDown={(e) => {
                      if ((e.key === 'Enter' || e.key === ' ') && pid) {
                        e.preventDefault()
                        router.push(`/projects/${pid}`)
                      }
                    }}
                    className={cn(
                      'cursor-pointer p-4 shadow-sm transition-colors hover:bg-gray-50 md:p-6',
                      newArrivalIds.has(n.id) && 'animate-slide-in-top',
                    )}
                  >
                    <div className="flex gap-3">
                      <AvatarCircle label={nameForAvatar} />
                      <div className="min-w-0 flex-1">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="truncate text-sm font-semibold text-text-primary">
                            {workerName}
                          </span>
                          <span className="text-text-disabled">·</span>
                          <span className="truncate text-sm text-text-secondary">{projectTitle}</span>
                        </div>
                        <div className="mt-1 flex flex-wrap items-center gap-2">
                          <Icon className="h-4 w-4 text-text-secondary" aria-hidden />
                          <span
                            className={cn(
                              'inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium',
                              className,
                            )}
                          >
                            {label}
                          </span>
                          <span className="text-sm text-text-secondary">
                            {t('phaseLine', { name: phaseName })}
                          </span>
                        </div>
                        <p className="mt-2 line-clamp-2 text-sm text-text-secondary">{n.body}</p>
                        <p className="mt-2 text-xs text-text-disabled">
                          {relativeTime(n.createdAt, locale)}
                        </p>
                      </div>
                      {previewUrl ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          src={previewUrl}
                          alt=""
                          className="h-12 w-12 shrink-0 rounded-md object-cover"
                        />
                      ) : null}
                    </div>
                  </Card>
                )
              })
            )}

            {nextCursor ? (
              <div className="flex justify-center py-4">
                <Button variant="secondary" onClick={() => void loadMore()} disabled={loadingMore}>
                  {loadingMore ? (
                    <>
                      <Loader2 className="mr-2 h-4 w-4 animate-spin" />
                      {t('loading')}
                    </>
                  ) : (
                    t('loadMore')
                  )}
                </Button>
              </div>
            ) : null}
          </div>
        </div>
      </div>
    </>
  )
}
