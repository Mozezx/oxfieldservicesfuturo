'use client'

import { useEffect, useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import { Activity, MapPinOff, Clock, User } from 'lucide-react'
import { Skeleton } from '@/components/ui/Skeleton'
import type { PhaseTimeSummary, PhaseTimeSessionItem } from '@/lib/queries/useTimeTracking'
import { formatDurationMs, formatHms } from './formatTime'

interface TimeStatsCardProps {
  summary: PhaseTimeSummary | undefined
  sessions: PhaseTimeSessionItem[] | undefined
  loading: boolean
  projectId: string
  phaseId: string
  assignedWorkerId?: string | null
  assignedWorker?: { id: string; user: { name: string; avatarUrl?: string | null } } | null
}

interface WorkerStat {
  id: string
  name: string
  totalMs: number
  /** Set when this worker owns the current ACTIVE session — used for live-tick. */
  activeSegmentStartedAt: string | null
}

/**
 * Hero stats line: total active time, geofence pause count, running flag,
 * and a breakdown of time per worker. The "total" tile is the live tick — if
 * the phase is currently running we add `now - currentSegmentStartedAt` to
 * the stored `totalActiveMs` so admins see the same number the worker sees
 * in the app. The worker tile is read-only: changing the phase's assigned
 * worker is handled elsewhere (Dispatch / Assignments panel). Here we let
 * admins inspect *who worked when*, since reassignments mean multiple workers
 * can have logged time on the same phase.
 */
export function TimeStatsCard({ summary, sessions, loading, assignedWorkerId, assignedWorker }: TimeStatsCardProps) {
  const t = useTranslations('phaseTimePanel')
  const [now, setNow] = useState<number>(() => Date.now())

  // Aggregate sessions by worker. Reassignments / re-opened phases can produce
  // multiple sessions per worker — sum their stored totalActiveMs.
  const workerStats = useMemo<WorkerStat[]>(() => {
    const map = new Map<string, WorkerStat>()
    for (const s of sessions ?? []) {
      if (!s.workerId) continue
      const name = s.worker?.user?.name?.trim() || s.workerId.slice(0, 8)
      const entry = map.get(s.workerId) ?? {
        id: s.workerId,
        name,
        totalMs: 0,
        activeSegmentStartedAt: null,
      }
      entry.totalMs += s.totalActiveMs ?? 0
      // The phase has at most one ACTIVE session; if this is it, attribute the
      // live tick to its worker.
      if (
        s.status === 'ACTIVE' &&
        summary?.isRunning &&
        summary.currentSegmentStartedAt &&
        !entry.activeSegmentStartedAt
      ) {
        entry.activeSegmentStartedAt = summary.currentSegmentStartedAt
      }
      map.set(s.workerId, entry)
    }
    return Array.from(map.values()).sort((a, b) => b.totalMs - a.totalMs)
  }, [sessions, summary?.isRunning, summary?.currentSegmentStartedAt])

  // Default the dropdown to the worker with an active session, then to the
  // currently-assigned worker if they're in the list, then to whoever logged
  // the most time.
  const defaultWorkerId = useMemo<string | undefined>(() => {
    const running = workerStats.find((w) => w.activeSegmentStartedAt)
    if (running) return running.id
    if (assignedWorkerId && workerStats.some((w) => w.id === assignedWorkerId)) {
      return assignedWorkerId
    }
    return workerStats[0]?.id
  }, [workerStats, assignedWorkerId])

  const [selectedWorkerId, setSelectedWorkerId] = useState<string | undefined>(undefined)
  const effectiveWorkerId = selectedWorkerId ?? defaultWorkerId
  const selected = workerStats.find((w) => w.id === effectiveWorkerId)
  const selectedRunning = !!selected?.activeSegmentStartedAt

  // Live tick — at 1Hz, only while the phase is running OR the selected worker
  // is currently active (covers both the global total and per-worker totals).
  useEffect(() => {
    if (!summary?.isRunning && !selectedRunning) return
    const id = setInterval(() => setNow(Date.now()), 1000)
    return () => clearInterval(id)
  }, [summary?.isRunning, selectedRunning])

  if (loading && !summary) {
    return (
      <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
        {Array.from({ length: 4 }).map((_, i) => (
          <Skeleton key={i} className="h-20 w-full rounded-lg" />
        ))}
      </div>
    )
  }

  const totalActiveMs = summary?.totalActiveMs ?? 0
  const liveExtra =
    summary?.isRunning && summary.currentSegmentStartedAt
      ? Math.max(0, now - new Date(summary.currentSegmentStartedAt).getTime())
      : 0
  const liveTotal = totalActiveMs + liveExtra

  const selectedLiveExtra = selected?.activeSegmentStartedAt
    ? Math.max(0, now - new Date(selected.activeSegmentStartedAt).getTime())
    : 0
  const selectedTotal = (selected?.totalMs ?? 0) + selectedLiveExtra

  // Fallback initial when no sessions exist yet — fall back to the assigned
  // worker just so the tile isn't visually empty.
  const fallbackInitial =
    !selected && assignedWorker?.user?.name
      ? assignedWorker.user.name.trim().slice(0, 1).toUpperCase()
      : null
  const selectedInitial = selected?.name?.trim().slice(0, 1).toUpperCase() ?? fallbackInitial

  return (
    <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
      <StatTile
        icon={<Clock className="w-4 h-4" aria-hidden />}
        label={t('totalActive')}
        primary={formatDurationMs(liveTotal)}
        secondary={summary?.isRunning ? formatHms(liveTotal) : undefined}
        accent={summary?.isRunning}
      />
      <StatTile
        icon={<MapPinOff className="w-4 h-4" aria-hidden />}
        label={t('geofencePauses')}
        primary={(summary?.geofencePauseCount ?? 0).toString()}
      />
      <StatTile
        icon={<Activity className="w-4 h-4" aria-hidden />}
        label={t('state')}
        primary={summary?.isRunning ? t('running') : t('idle')}
        accent={summary?.isRunning}
      />
      <div
        className={[
          'rounded-lg border p-3 flex flex-col gap-1 min-w-0 transition-colors',
          selectedRunning
            ? 'border-accent/40 bg-accent/5'
            : 'border-border bg-surface',
        ].join(' ')}
      >
        <div className="flex items-center gap-1.5 text-text-secondary text-[11px] font-medium uppercase tracking-wider">
          <span className={selectedRunning ? 'text-accent' : 'text-text-disabled'}>
            <User className="w-4 h-4" aria-hidden />
          </span>
          <span className="truncate">{t('worker')}</span>
        </div>
        {workerStats.length === 0 ? (
          <div className="flex items-center gap-1.5 min-w-0 mt-0.5">
            {fallbackInitial && (
              <span className="w-5 h-5 rounded-full bg-surface-hover border border-border flex items-center justify-center text-[10px] font-semibold text-text-secondary shrink-0">
                {fallbackInitial}
              </span>
            )}
            <span className="font-semibold text-base truncate text-text-primary">
              {assignedWorker?.user?.name ?? '—'}
            </span>
          </div>
        ) : (
          <>
            <div className="flex items-center gap-1.5 min-w-0 mt-0.5">
              {selectedInitial && (
                <span className="w-5 h-5 rounded-full bg-surface-hover border border-border flex items-center justify-center text-[10px] font-semibold text-text-secondary shrink-0">
                  {selectedInitial}
                </span>
              )}
              <select
                aria-label={t('worker')}
                value={effectiveWorkerId ?? ''}
                onChange={(e) => setSelectedWorkerId(e.target.value || undefined)}
                className="flex-1 min-w-0 rounded-md border border-border bg-surface px-2 py-1 text-sm text-text-primary focus:outline-none focus:ring-2 focus:ring-accent"
              >
                {workerStats.map((w) => (
                  <option key={w.id} value={w.id}>
                    {w.name}
                  </option>
                ))}
              </select>
            </div>
            <div className="flex items-baseline gap-2 min-w-0">
              <span
                className={[
                  'font-semibold text-sm truncate tabular-nums',
                  selectedRunning ? 'text-accent' : 'text-text-primary',
                ].join(' ')}
              >
                {formatDurationMs(selectedTotal)}
              </span>
              {selectedRunning && (
                <span className="text-text-disabled text-xs font-mono tabular-nums">
                  {formatHms(selectedTotal)}
                </span>
              )}
            </div>
          </>
        )}
      </div>
    </div>
  )
}

function StatTile({
  icon,
  label,
  primary,
  secondary,
  accent,
}: {
  icon: React.ReactNode
  label: string
  primary: string
  secondary?: string
  accent?: boolean
}) {
  return (
    <div
      className={[
        'rounded-lg border p-3 flex flex-col gap-1 min-w-0 transition-colors',
        accent
          ? 'border-accent/40 bg-accent/5'
          : 'border-border bg-surface',
      ].join(' ')}
    >
      <div className="flex items-center gap-1.5 text-text-secondary text-[11px] font-medium uppercase tracking-wider">
        <span className={accent ? 'text-accent' : 'text-text-disabled'}>{icon}</span>
        <span className="truncate">{label}</span>
      </div>
      <div className="flex items-baseline gap-2 min-w-0">
        <span
          className={[
            'font-semibold text-base truncate',
            accent ? 'text-accent' : 'text-text-primary',
          ].join(' ')}
        >
          {primary}
        </span>
        {secondary && (
          <span className="text-text-disabled text-xs font-mono tabular-nums">
            {secondary}
          </span>
        )}
      </div>
    </div>
  )
}
