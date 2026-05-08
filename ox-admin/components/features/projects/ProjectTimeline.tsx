'use client'

import { useCallback, useEffect, useMemo, useState } from 'react'
import { useLocale, useTranslations } from 'next-intl'
import api from '@/lib/api'
import { Button } from '@/components/ui/Button'
import { Card } from '@/components/ui/Card'
import { Modal } from '@/components/ui/Modal'
import { Skeleton } from '@/components/ui/Skeleton'
import { EvidenceLocationLabel } from '@/components/features/maps/EvidenceLocationLabel'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatRelativeTime } from '@/lib/utils/relativeTime'
import { cn } from '@/lib/utils/cn'
import {
  Banknote,
  Camera,
  CheckCircle2,
  ChevronDown,
  ChevronRight,
  Clock,
  MessageSquare,
  XCircle,
} from 'lucide-react'

export type TimelineEventType =
  | 'phase_started'
  | 'evidence_uploaded'
  | 'phase_validated'
  | 'payment_released'
  | 'worker_comment'
  | 'phase_rejected'

export type ProjectTimelineEvent = {
  id: string
  type: TimelineEventType
  timestamp: string
  actor: {
    id: string
    name: string
    avatarUrl: string | null
    role: string
  }
  phase: { id: string; name: string; order: number }
  evidence?: {
    id: string
    fileUrl: string
    annotationData: unknown
    latitude: number | null
    longitude: number | null
  }
  comment?: string
  metadata: Record<string, unknown>
}

type TimelineResponse = {
  events: ProjectTimelineEvent[]
  nextCursor: string | null
}

const PAGE_SIZE = 20

type FilterKey = 'photos' | 'payments' | 'comments'

const FILTER_TYPES: Record<FilterKey, TimelineEventType[]> = {
  photos: ['evidence_uploaded'],
  payments: ['payment_released'],
  comments: ['worker_comment'],
}

function Avatar({ name, url }: { name: string; url: string | null }) {
  const initials =
    name
      .split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((s) => s[0])
      .join('')
      .toUpperCase()
      .slice(0, 2) || '?'

  if (url) {
    return (
      <img
        src={url}
        alt=""
        className="w-9 h-9 md:w-10 md:h-10 rounded-full object-cover border border-border shrink-0"
      />
    )
  }

  return (
    <div
      className="w-9 h-9 md:w-10 md:h-10 rounded-full bg-surface-hover border border-border flex items-center justify-center text-xs font-medium text-text-secondary shrink-0"
      aria-hidden
    >
      {initials}
    </div>
  )
}

function eventDotClass(type: TimelineEventType): string {
  switch (type) {
    case 'evidence_uploaded':
      return 'bg-blue-500'
    case 'phase_validated':
      return 'bg-green-500'
    case 'phase_rejected':
      return 'bg-red-500'
    case 'payment_released':
      return 'bg-emerald-500'
    case 'worker_comment':
      return 'bg-gray-400'
    default:
      return 'bg-sky-500'
  }
}

function EventIcon({ type }: { type: TimelineEventType }) {
  const cls = 'w-3 h-3 shrink-0'
  switch (type) {
    case 'evidence_uploaded':
      return <Camera className={cn(cls, 'text-blue-600')} />
    case 'phase_validated':
      return <CheckCircle2 className={cn(cls, 'text-green-600')} />
    case 'phase_rejected':
      return <XCircle className={cn(cls, 'text-red-600')} />
    case 'payment_released':
      return <Banknote className={cn(cls, 'text-emerald-600')} />
    case 'worker_comment':
      return <MessageSquare className={cn(cls, 'text-gray-500')} />
    default:
      return <Clock className={cn(cls, 'text-sky-600')} />
  }
}

function buildTypesQuery(active: Set<FilterKey>): string | undefined {
  if (active.size === 0) return undefined
  const types = new Set<TimelineEventType>()
  Array.from(active).forEach((k) => {
    FILTER_TYPES[k].forEach((t) => types.add(t))
  })
  return Array.from(types).join(',')
}

interface ProjectTimelineProps {
  projectId: string
}

export function ProjectTimeline({ projectId }: ProjectTimelineProps) {
  const t = useTranslations('projectTimeline')
  const locale = useLocale()
  const [open, setOpen] = useState(true)
  const [filters, setFilters] = useState<Set<FilterKey>>(new Set())
  const [events, setEvents] = useState<ProjectTimelineEvent[]>([])
  const [nextCursor, setNextCursor] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const [loadingMore, setLoadingMore] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [lightboxUrl, setLightboxUrl] = useState<string | null>(null)

  const typesParam = useMemo(() => buildTypesQuery(filters), [filters])

  const fetchPage = useCallback(
    async (cursor: string | null, append: boolean) => {
      const params = new URLSearchParams()
      params.set('limit', String(PAGE_SIZE))
      if (cursor) params.set('cursor', cursor)
      if (typesParam) params.set('types', typesParam)

      const { data } = await api.get<TimelineResponse>(
        `/projects/${projectId}/timeline?${params.toString()}`,
      )

      setNextCursor(data.nextCursor ?? null)
      setEvents((prev) => {
        if (!append) return data.events
        const seen = new Set(prev.map((e) => e.id))
        const merged = [...prev]
        for (const e of data.events) {
          if (!seen.has(e.id)) {
            seen.add(e.id)
            merged.push(e)
          }
        }
        return merged
      })
    },
    [projectId, typesParam],
  )

  useEffect(() => {
    let cancelled = false
    setLoading(true)
    setError(null)
    setEvents([])
    setNextCursor(null)

    fetchPage(null, false)
      .catch((err: unknown) => {
        if (cancelled) return
        const msg =
          err && typeof err === 'object' && 'response' in err
            ? String((err as { response?: { data?: { message?: string } } }).response?.data?.message ?? '')
            : ''
        setError(msg || t('loadError'))
      })
      .finally(() => {
        if (!cancelled) setLoading(false)
      })

    return () => {
      cancelled = true
    }
  }, [fetchPage, t])

  async function loadMore() {
    if (!nextCursor || loadingMore) return
    setLoadingMore(true)
    setError(null)
    try {
      await fetchPage(nextCursor, true)
    } catch {
      setError(t('loadError'))
    } finally {
      setLoadingMore(false)
    }
  }

  function toggleFilter(key: FilterKey) {
    setFilters((prev) => {
      const next = new Set(prev)
      if (next.has(key)) next.delete(key)
      else next.add(key)
      return next
    })
  }

  function describeEvent(ev: ProjectTimelineEvent): string {
    const phaseName = ev.phase.name
    switch (ev.type) {
      case 'evidence_uploaded':
        return t('descEvidence', { phase: phaseName })
      case 'phase_validated':
        return t('descValidated', { phase: phaseName })
      case 'phase_rejected':
        return t('descRejected', { phase: phaseName })
      case 'phase_started':
        return t('descPhaseStarted', { phase: phaseName })
      case 'worker_comment':
        return ev.comment?.trim() ? ev.comment.trim() : t('descCommentFallback')
      case 'payment_released': {
        const raw = ev.metadata.amount
        const amount =
          typeof raw === 'number' ? raw : typeof raw === 'string' ? Number(raw) : NaN
        if (!Number.isNaN(amount)) {
          return t('descPaymentAmount', { amount: formatCurrency(amount) })
        }
        return t('descPayment')
      }
      default:
        return phaseName
    }
  }

  return (
    <Card className="overflow-hidden">
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        className="flex w-full items-center gap-2 text-left py-1 min-w-0"
        aria-expanded={open}
      >
        {open ? (
          <ChevronDown className="w-5 h-5 text-text-secondary shrink-0" />
        ) : (
          <ChevronRight className="w-5 h-5 text-text-secondary shrink-0" />
        )}
        <Clock className="w-5 h-5 text-accent shrink-0" />
        <h3 className="text-text-primary font-semibold text-base md:text-lg flex-1 min-w-0">
          {t('title')}
        </h3>
      </button>

      {open && (
        <div className="mt-4 pt-4 border-t border-border space-y-4">
          <div className="flex flex-wrap gap-2">
            {(['photos', 'payments', 'comments'] as const).map((key) => {
              const on = filters.has(key)
              return (
                <button
                  key={key}
                  type="button"
                  onClick={() => toggleFilter(key)}
                  className={cn(
                    'inline-flex items-center rounded-full px-3 py-1 text-xs font-medium transition-colors border',
                    on
                      ? 'bg-accent text-white border-accent'
                      : 'bg-surface-hover text-text-secondary border-border hover:bg-surface-hover/80',
                  )}
                >
                  {t(`filter.${key}`)}
                </button>
              )
            })}
          </div>

          {error && (
            <p className="text-sm text-error" role="alert">
              {error}
            </p>
          )}

          {loading ? (
            <div className="space-y-3 pl-1 border-l-2 border-gray-200 ml-2">
              <Skeleton className="h-14 w-full max-w-xl ml-4" />
              <Skeleton className="h-20 w-full max-w-xl ml-4" />
              <Skeleton className="h-16 w-full max-w-lg ml-4" />
            </div>
          ) : events.length === 0 ? (
            <p className="text-sm text-text-secondary py-6 text-center">{t('empty')}</p>
          ) : (
            <>
              <div className="border-l-2 border-gray-200 ml-2 md:ml-3 space-y-0">
                {events.map((ev) => (
                  <div key={ev.id} className="relative pl-6 md:pl-8 pb-6 last:pb-0">
                    <div
                      className={cn(
                        'absolute left-0 top-1.5 -translate-x-1/2 w-3 h-3 rounded-full border-2 border-white shadow-sm',
                        eventDotClass(ev.type),
                      )}
                    />
                    <div className="flex gap-3 min-w-0">
                      <Avatar name={ev.actor.name} url={ev.actor.avatarUrl} />
                      <div className="flex-1 min-w-0 space-y-1">
                        <div className="flex flex-wrap items-center gap-2 gap-y-1">
                          <span className="text-sm font-medium text-text-primary">{ev.actor.name}</span>
                          <span className="text-xs text-text-secondary">
                            · {formatRelativeTime(ev.timestamp, locale)}
                          </span>
                        </div>
                        <div className="flex items-start gap-2 min-w-0">
                          <EventIcon type={ev.type} />
                          <p className="text-sm text-text-primary leading-snug flex-1 min-w-0">
                            {describeEvent(ev)}
                          </p>
                        </div>
                        {ev.type === 'evidence_uploaded' && ev.evidence?.fileUrl && (
                          <div className="mt-2 space-y-1">
                            <button
                              type="button"
                              onClick={() => setLightboxUrl(ev.evidence!.fileUrl)}
                              className="block rounded-md overflow-hidden border border-border focus:outline-none focus:ring-2 focus:ring-accent/50"
                            >
                              {/* eslint-disable-next-line @next/next/no-img-element */}
                              <img
                                src={ev.evidence.fileUrl}
                                alt=""
                                className="w-16 h-16 object-cover"
                              />
                            </button>
                            {ev.evidence.latitude != null && ev.evidence.longitude != null && (
                              <EvidenceLocationLabel
                                latitude={ev.evidence.latitude}
                                longitude={ev.evidence.longitude}
                                compact
                                className="max-w-[260px]"
                              />
                            )}
                          </div>
                        )}
                      </div>
                    </div>
                  </div>
                ))}
              </div>

              {nextCursor && (
                <div className="flex justify-center pt-2">
                  <Button
                    type="button"
                    variant="secondary"
                    onClick={loadMore}
                    isLoading={loadingMore}
                    disabled={loadingMore}
                  >
                    {t('loadMore')}
                  </Button>
                </div>
              )}
            </>
          )}
        </div>
      )}

      <Modal
        isOpen={!!lightboxUrl}
        onClose={() => setLightboxUrl(null)}
        title={t('imagePreview')}
        className="max-w-4xl w-full p-4 sm:p-6"
      >
        {lightboxUrl && (
          <div className="flex flex-col items-center">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              src={lightboxUrl}
              alt=""
              className="max-h-[80vh] w-auto max-w-full object-contain rounded-md"
            />
          </div>
        )}
      </Modal>
    </Card>
  )
}
