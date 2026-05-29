'use client'

import { useEffect, useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import type {
  PhaseTimeSegment,
  PhaseTimeSegmentReason,
  PhaseTimeSessionItem,
} from '@/lib/queries/useTimeTracking'
import { formatDurationMs, formatHm, formatLocalDateTime } from './formatTime'

interface SegmentTimelineProps {
  session: PhaseTimeSessionItem | undefined
}

/**
 * Horizontal timeline of segments. Each active segment is rendered in the
 * accent color; the gaps between consecutive segments are painted in the
 * tone that matches the *previous* segment's `endReason` — that's what
 * communicates "this gap is a geofence pause" vs "this gap is a manual
 * pause". Width is proportional to `(now - openedAt)` so a still-running
 * session keeps growing on the right.
 */
export function SegmentTimeline({ session }: SegmentTimelineProps) {
  const t = useTranslations('phaseTimePanel')
  const [now, setNow] = useState<number>(() => Date.now())

  // While the session is still active, tick once a minute so the timeline
  // scale follows real time. The big bars don't need a 1Hz update — minute
  // granularity is more than enough for the visual.
  const stillRunning = session?.status === 'ACTIVE'
  useEffect(() => {
    if (!stillRunning) return
    const id = setInterval(() => setNow(Date.now()), 60_000)
    return () => clearInterval(id)
  }, [stillRunning])

  const bars = useMemo(() => {
    if (!session) return null
    const sessionStart = new Date(session.openedAt).getTime()
    const sessionEnd = session.closedAt
      ? new Date(session.closedAt).getTime()
      : now
    const total = Math.max(1, sessionEnd - sessionStart)

    const segs = [...session.segments].sort(
      (a, b) =>
        new Date(a.startedAt).getTime() - new Date(b.startedAt).getTime(),
    )

    const pieces: Array<{
      kind: 'active' | 'pause'
      reason: PhaseTimeSegmentReason | null | undefined
      leftPct: number
      widthPct: number
      startsAt: string
      endsAt: string
      durationMs: number
    }> = []

    let cursor = sessionStart
    for (const s of segs) {
      const segStart = new Date(s.startedAt).getTime()
      const segEnd = s.endedAt ? new Date(s.endedAt).getTime() : sessionEnd
      // gap before this segment → previous segment's endReason (or null for
      // the very first prelude).
      if (segStart > cursor) {
        const prev = pieces[pieces.length - 1]
        const reason = prev?.kind === 'active' ? prev.reason ?? null : null
        pieces.push({
          kind: 'pause',
          reason,
          leftPct: ((cursor - sessionStart) / total) * 100,
          widthPct: ((segStart - cursor) / total) * 100,
          startsAt: new Date(cursor).toISOString(),
          endsAt: new Date(segStart).toISOString(),
          durationMs: segStart - cursor,
        })
      }
      pieces.push({
        kind: 'active',
        reason: s.endReason,
        leftPct: ((segStart - sessionStart) / total) * 100,
        widthPct: ((segEnd - segStart) / total) * 100,
        startsAt: s.startedAt,
        endsAt: s.endedAt ?? new Date(sessionEnd).toISOString(),
        durationMs: segEnd - segStart,
      })
      cursor = Math.max(cursor, segEnd)
    }
    // Trailing pause to the end of the session window (eg. session closed
    // for a non-time reason while the last segment ended earlier).
    if (cursor < sessionEnd) {
      pieces.push({
        kind: 'pause',
        reason: null,
        leftPct: ((cursor - sessionStart) / total) * 100,
        widthPct: ((sessionEnd - cursor) / total) * 100,
        startsAt: new Date(cursor).toISOString(),
        endsAt: new Date(sessionEnd).toISOString(),
        durationMs: sessionEnd - cursor,
      })
    }
    return { sessionStart, sessionEnd, total, pieces, segs }
  }, [session, now])

  if (!session) return null
  if (!bars) return null

  const { sessionStart, sessionEnd, pieces, segs } = bars
  const ticks = pickTicks(sessionStart, sessionEnd)

  return (
    <div className="space-y-3">
      <div className="flex items-center justify-between gap-2 flex-wrap">
        <h4 className="text-text-primary font-semibold text-sm">
          {t('timeline')}
        </h4>
        <Legend />
      </div>

      <div className="relative">
        <div className="relative h-10 rounded-md bg-surface-hover/60 border border-border overflow-hidden">
          {pieces.map((p, i) => (
            <div
              key={i}
              className={pieceClass(p.kind, p.reason)}
              style={{ left: `${p.leftPct}%`, width: `${p.widthPct}%` }}
              title={pieceTitle(t, p)}
            />
          ))}
        </div>
        <div className="relative h-5 mt-1">
          {ticks.map((tk) => (
            <div
              key={tk.atMs}
              className="absolute -translate-x-1/2 text-[11px] text-text-disabled font-mono tabular-nums"
              style={{ left: `${tk.leftPct}%` }}
            >
              {formatHm(new Date(tk.atMs).toISOString())}
            </div>
          ))}
        </div>
      </div>

      <ul className="text-xs text-text-secondary space-y-1 max-h-40 overflow-auto pr-1">
        {segs.length === 0 && (
          <li className="italic text-text-disabled">{t('noSegments')}</li>
        )}
        {segs.map((s) => (
          <li key={s.id} className="flex items-baseline gap-2 min-w-0">
            <span className="inline-flex w-2 h-2 rounded-full bg-accent shrink-0" />
            <span className="font-mono tabular-nums shrink-0">
              {formatHm(s.startedAt)}–{s.endedAt ? formatHm(s.endedAt) : '··:··'}
            </span>
            <span className="text-text-primary truncate flex-1">
              {formatDurationMs(s.durationMs ?? (s.endedAt
                ? new Date(s.endedAt).getTime() - new Date(s.startedAt).getTime()
                : null))}
            </span>
            <span className="text-text-disabled text-[11px] truncate">
              {reasonLabel(t, s.endReason)}
            </span>
          </li>
        ))}
      </ul>
    </div>
  )
}

function pieceClass(
  kind: 'active' | 'pause',
  reason: PhaseTimeSegmentReason | null | undefined,
): string {
  const base = 'absolute top-0 bottom-0'
  if (kind === 'active') {
    return `${base} bg-accent`
  }
  if (reason === 'GEOFENCE_EXIT') {
    return `${base} bg-amber-400/45`
  }
  if (reason === 'MANUAL_PAUSE') {
    return `${base} bg-text-disabled/40`
  }
  return `${base} bg-transparent`
}

function pieceTitle(
  t: ReturnType<typeof useTranslations>,
  p: {
    kind: 'active' | 'pause'
    reason: PhaseTimeSegmentReason | null | undefined
    startsAt: string
    endsAt: string
    durationMs: number
  },
) {
  const label = p.kind === 'active' ? t('legendActive') : reasonLabel(t, p.reason ?? null)
  return `${label} · ${formatDurationMs(p.durationMs)} (${formatLocalDateTime(p.startsAt)} → ${formatLocalDateTime(p.endsAt)})`
}

function reasonLabel(
  t: ReturnType<typeof useTranslations>,
  reason: PhaseTimeSegmentReason | null,
): string {
  switch (reason) {
    case 'GEOFENCE_EXIT':
      return t('reasonGeofenceExit')
    case 'MANUAL_PAUSE':
      return t('reasonManualPause')
    case 'PHASE_CLOSED':
      return t('reasonPhaseClosed')
    case 'APP_TERMINATED':
      return t('reasonAppTerminated')
    case 'ASSIGNMENT_REMOVED':
      return t('reasonAssignmentRemoved')
    case null:
    case undefined:
      return t('legendIdle')
    default:
      return reason ?? ''
  }
}

function Legend() {
  const t = useTranslations('phaseTimePanel')
  return (
    <div className="flex items-center gap-3 text-[11px] text-text-secondary">
      <LegendDot className="bg-accent" label={t('legendActive')} />
      <LegendDot className="bg-amber-400/70" label={t('legendGeofencePause')} />
      <LegendDot className="bg-text-disabled/50" label={t('legendManualPause')} />
    </div>
  )
}

function LegendDot({ className, label }: { className: string; label: string }) {
  return (
    <span className="inline-flex items-center gap-1.5">
      <span className={`inline-block w-2.5 h-2.5 rounded-sm ${className}`} />
      <span>{label}</span>
    </span>
  )
}

/** Picks 4–6 tick positions across the session range. */
function pickTicks(
  startMs: number,
  endMs: number,
): Array<{ atMs: number; leftPct: number }> {
  const span = Math.max(1, endMs - startMs)
  const count = 5
  const out: Array<{ atMs: number; leftPct: number }> = []
  for (let i = 0; i < count; i++) {
    const at = startMs + (span * i) / (count - 1)
    out.push({ atMs: at, leftPct: (i / (count - 1)) * 100 })
  }
  return out
}
