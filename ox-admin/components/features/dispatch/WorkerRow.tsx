'use client'

import { useDroppable } from '@dnd-kit/core'
import { cn } from '@/lib/utils/cn'
import {
  calcSnappedTimelineLayout,
  DAY_END_HOUR,
  DAY_START_HOUR,
  DEFAULT_SNAP_MINUTES,
  HOUR_WIDTH_PCT,
  TOTAL_HOURS,
  pctToEndTimeIso,
} from '@/lib/dispatch/timeline-math'
import type { DispatchPhase, DispatchWorker } from '@/lib/queries/useDispatch'
import { PhaseCard } from './PhaseCard'
import { useState, useEffect, useRef, useCallback } from 'react'

interface WorkerRowProps {
  worker: DispatchWorker
  phases: DispatchPhase[]
  view: 'day' | 'week' | 'month'
  rangeStart: string
  rangeEnd: string
  rowHeight?: number
  snapMinutes?: number
  onScheduleClick?: (phase: DispatchPhase) => void
  onRescheduleEnd?: (phase: DispatchPhase, newEndAt: string) => void
}

/** Vertical hour guides shared by axis + rows */
function TimelineGridLines({ className, snapMinutes = 60 }: { className?: string; snapMinutes?: number }) {
  const totalMinutes = TOTAL_HOURS * 60
  const lines: { pct: number; isHour: boolean }[] = []
  for (let m = 0; m < totalMinutes; m += snapMinutes) {
    lines.push({ pct: (m / 60 / TOTAL_HOURS) * 100, isHour: m % 60 === 0 })
  }
  return (
    <div className={cn('pointer-events-none absolute inset-0', className)} aria-hidden>
      {lines.map(({ pct, isHour }) => (
        <div
          key={pct}
          className={cn('absolute top-0 bottom-0 border-l', isHour ? 'border-border' : 'border-border/30')}
          style={{ left: `${pct}%` }}
        />
      ))}
      <div className="absolute top-0 bottom-0 right-0 border-r border-border" />
    </div>
  )
}

export function WorkerRow({
  worker,
  phases,
  view,
  rangeStart,
  rowHeight = 72,
  snapMinutes = DEFAULT_SNAP_MINUTES,
  onScheduleClick,
  onRescheduleEnd,
}: WorkerRowProps) {
  const { setNodeRef, isOver } = useDroppable({
    id: `worker-${worker.id}`,
    data: { workerId: worker.id, type: 'worker-row' },
  })

  if (view === 'day') {
    return (
      <DayTimelineRow
        worker={worker}
        phases={phases}
        rowHeight={rowHeight}
        snapMinutes={snapMinutes}
        droppableRef={setNodeRef}
        isOver={isOver}
        onScheduleClick={onScheduleClick}
        onRescheduleEnd={onRescheduleEnd}
        rangeStart={rangeStart}
      />
    )
  }

  return (
    <div
      ref={setNodeRef}
      style={{ minHeight: rowHeight }}
      className={cn(
        'flex min-h-[48px] flex-1 flex-col gap-2 rounded-lg border p-2 transition-colors',
        isOver ? 'border-accent/50 bg-accent/5' : 'border-transparent bg-transparent hover:bg-surface-hover/30',
      )}
    >
      {phases.length === 0 ? (
        <div className="flex min-h-[48px] flex-1 items-center justify-center">
          <span className="text-xs italic text-text-disabled">
            {isOver ? 'Soltar aqui' : 'Sem fases'}
          </span>
        </div>
      ) : (
        phases.map((phase) => <PhaseCard key={phase.id} phase={phase} variant="board" />)
      )}
    </div>
  )
}

type ResizeState = {
  phase: DispatchPhase
  rowRect: DOMRect
  previewWidthPct: number
}

interface DayTimelineRowProps {
  worker: DispatchWorker
  phases: DispatchPhase[]
  rowHeight: number
  snapMinutes: number
  droppableRef: (node: HTMLElement | null) => void
  isOver: boolean
  onScheduleClick?: (phase: DispatchPhase) => void
  onRescheduleEnd?: (phase: DispatchPhase, newEndAt: string) => void
  rangeStart?: string
}

function DayTimelineRow({
  worker,
  phases,
  rowHeight,
  snapMinutes,
  droppableRef,
  isOver,
  onScheduleClick,
  onRescheduleEnd,
  rangeStart = '',
}: DayTimelineRowProps) {
  const rowRef = useRef<HTMLDivElement>(null)
  const [resizing, setResizing] = useState<ResizeState | null>(null)

  const handleResizeStart = useCallback(
    (phase: DispatchPhase, e: React.PointerEvent) => {
      const rowEl = rowRef.current
      if (!rowEl) return
      const rowRect = rowEl.getBoundingClientRect()
      const layout = calcSnappedTimelineLayout(phase.scheduledStartAt!, phase.scheduledEndAt, snapMinutes)
      setResizing({ phase, rowRect, previewWidthPct: layout?.widthPct ?? HOUR_WIDTH_PCT })
    },
    [snapMinutes],
  )

  useEffect(() => {
    if (!resizing) return

    const handleMove = (e: PointerEvent) => {
      const pct = (e.clientX - resizing.rowRect.left) / resizing.rowRect.width
      const layout = calcSnappedTimelineLayout(resizing.phase.scheduledStartAt!, null, snapMinutes)
      if (!layout) return
      const minWidth = (snapMinutes / 60 / TOTAL_HOURS) * 100
      const newWidth = Math.max(minWidth, Math.min(100 - layout.leftPct, pct * 100 - layout.leftPct))
      setResizing((prev) => (prev ? { ...prev, previewWidthPct: newWidth } : null))
    }

    const handleUp = (e: PointerEvent) => {
      const pct = (e.clientX - resizing.rowRect.left) / resizing.rowRect.width
      const dateStr = rangeStart.substring(0, 10)
      const newEndAt = pctToEndTimeIso(pct, dateStr, snapMinutes)
      onRescheduleEnd?.(resizing.phase, newEndAt)
      setResizing(null)
    }

    window.addEventListener('pointermove', handleMove)
    window.addEventListener('pointerup', handleUp)
    return () => {
      window.removeEventListener('pointermove', handleMove)
      window.removeEventListener('pointerup', handleUp)
    }
  }, [resizing, snapMinutes, rangeStart, onRescheduleEnd])

  const scheduled = phases.filter((p) => p.scheduledStartAt)
  const unscheduled = phases.filter((p) => !p.scheduledStartAt)

  return (
    <div
      id={`timeline-row-${worker.id}`}
      ref={(node) => {
        ;(rowRef as React.MutableRefObject<HTMLDivElement | null>).current = node
        droppableRef(node)
      }}
      style={{ height: rowHeight, cursor: resizing ? 'col-resize' : undefined }}
      className={cn(
        'relative w-full flex-1 border-b border-border transition-colors',
        isOver && 'bg-accent/5',
      )}
    >
      <TimelineGridLines snapMinutes={snapMinutes} />

      {isOver && (
        <div className="pointer-events-none absolute inset-0 flex items-center justify-center">
          <span className="text-xs font-medium text-accent opacity-70">Soltar para agendar</span>
        </div>
      )}

      {unscheduled.map((p, index) => (
        <PhaseCard
          key={p.id}
          phase={p}
          variant="timeline"
          rowHeight={rowHeight}
          unscheduled
          style={{
            left: `${Math.min(index * HOUR_WIDTH_PCT, 100 - HOUR_WIDTH_PCT)}%`,
            width: `${HOUR_WIDTH_PCT}%`,
          }}
        />
      ))}

      {scheduled.map((phase) => {
        const layout = calcSnappedTimelineLayout(phase.scheduledStartAt!, phase.scheduledEndAt, snapMinutes)
        if (!layout) return null
        const isResizing = resizing?.phase.id === phase.id

        return (
          <PhaseCard
            key={phase.id}
            phase={phase}
            variant="timeline"
            rowHeight={rowHeight}
            style={{
              left: `${layout.leftPct}%`,
              width: isResizing ? `${resizing!.previewWidthPct}%` : `${layout.widthPct}%`,
              transition: isResizing ? 'none' : undefined,
              zIndex: isResizing ? 20 : undefined,
            }}
            onResizeStart={onRescheduleEnd ? handleResizeStart : undefined}
          />
        )
      })}
    </div>
  )
}

/** Hour axis header — rendered once above all WorkerRows in day view */
export function TimelineHourAxis({ snapMinutes = 60 }: { snapMinutes?: number }) {
  const hours = Array.from({ length: TOTAL_HOURS + 1 }, (_, i) => DAY_START_HOUR + i)
  return (
    <div className="relative h-7 select-none border-b-2 border-border bg-surface-hover/60">
      <TimelineGridLines snapMinutes={snapMinutes} />
      {hours.map((h) => {
        const pct = ((h - DAY_START_HOUR) / TOTAL_HOURS) * 100
        return (
          <span
            key={h}
            className="absolute z-[1] -translate-x-1/2 text-[10px] font-mono font-medium leading-7 text-text-secondary"
            style={{ left: `${pct}%` }}
          >
            {String(h).padStart(2, '0')}h
          </span>
        )
      })}
    </div>
  )
}
