'use client'

import { useCallback, useEffect, useRef, useState } from 'react'
import {
  calcSnappedTimelineLayout,
  HOUR_WIDTH_PCT,
  TOTAL_HOURS,
  pctToEndTimeIso,
} from '@/lib/dispatch/timeline-math'
import type { DispatchPhase } from '@/lib/queries/useDispatch'

type ResizeState = {
  phase: DispatchPhase
  rowRect: DOMRect
  previewWidthPct: number
}

interface UseTimelineResizeOptions {
  snapMinutes: number
  /** Day window start ISO — supplies the calendar day the new end time lands on. */
  rangeStart: string
  /** Called on pointer-up with the snapped new end-time ISO for the resized phase. */
  onRescheduleEnd?: (phase: DispatchPhase, newEndAt: string) => void
}

/**
 * Right-edge resize for a day-timeline phase block. Shared by the worker lane
 * ([WorkerRow]) and the crew lane ([CrewRow]) so both behave identically:
 * grab the handle, drag horizontally to grow/shrink the block (snapped), and
 * commit the new `scheduledEndAt` on release. Attach the returned `rowRef` to
 * the row element and feed `handleResizeStart` to `PhaseCard.onResizeStart`.
 */
export function useTimelineResize({ snapMinutes, rangeStart, onRescheduleEnd }: UseTimelineResizeOptions) {
  const rowRef = useRef<HTMLDivElement | null>(null)
  const [resizing, setResizing] = useState<ResizeState | null>(null)

  const handleResizeStart = useCallback(
    (phase: DispatchPhase, _e: React.PointerEvent) => {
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

  return { rowRef, resizing, handleResizeStart }
}
