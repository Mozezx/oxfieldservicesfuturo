import { parseISO } from 'date-fns'

export const DAY_START_HOUR = 7
export const DAY_END_HOUR = 20
export const TOTAL_HOURS = DAY_END_HOUR - DAY_START_HOUR

export const DEFAULT_ROW_HEIGHT = 72
export const MIN_ROW_HEIGHT = 56
export const MAX_ROW_HEIGHT = 128

export const SNAP_OPTIONS = [60, 30, 15, 10, 5] as const
export type SnapMinutes = (typeof SNAP_OPTIONS)[number]
export const DEFAULT_SNAP_MINUTES: SnapMinutes = 15

/** Width of one hour column as % of the day timeline. */
export const HOUR_WIDTH_PCT = (1 / TOTAL_HOURS) * 100

/** Minimum block width = one snap slot (using default snap). */
export const MIN_SLOT_WIDTH_PCT = (DEFAULT_SNAP_MINUTES / 60 / TOTAL_HOURS) * 100

function snapHourFloat(hourFloat: number, snapMins: number): number {
  const h = Math.floor(hourFloat)
  const mins = Math.round(((hourFloat - h) * 60) / snapMins) * snapMins
  return h + Math.min(mins, 60 - snapMins) / 60
}

/** Exact scheduled times for rendering — unaffected by snap grid changes. */
export function calcTimelineLayout(
  startIso: string,
  endIso: string | null,
): { leftPct: number; widthPct: number } | null {
  try {
    const start = parseISO(startIso)
    let startHour = start.getHours() + start.getMinutes() / 60 + start.getSeconds() / 3600
    if (startHour < DAY_START_HOUR || startHour >= DAY_END_HOUR) return null
    startHour = Math.max(DAY_START_HOUR, Math.min(startHour, DAY_END_HOUR - 1 / 60))

    const end = endIso ? parseISO(endIso) : new Date(start.getTime() + 60 * 60 * 1000)
    let endHour = end.getHours() + end.getMinutes() / 60 + end.getSeconds() / 3600
    endHour = Math.max(startHour + 5 / 60, Math.min(endHour, DAY_END_HOUR))

    let leftPct = ((startHour - DAY_START_HOUR) / TOTAL_HOURS) * 100
    let widthPct = ((endHour - startHour) / TOTAL_HOURS) * 100
    widthPct = Math.max(widthPct, MIN_SLOT_WIDTH_PCT)

    if (leftPct >= 100) return null
    if (leftPct + widthPct > 100) widthPct = 100 - leftPct

    return { leftPct, widthPct }
  } catch {
    return null
  }
}

/** Snapped layout for drag/resize previews and drop targets only. */
export function calcSnappedTimelineLayout(
  startIso: string,
  endIso: string | null,
  snapMins: number = DEFAULT_SNAP_MINUTES,
): { leftPct: number; widthPct: number } | null {
  try {
    const minSlotWidthPct = (snapMins / 60 / TOTAL_HOURS) * 100
    const start = parseISO(startIso)
    let startHour = start.getHours() + start.getMinutes() / 60
    if (startHour < DAY_START_HOUR || startHour >= DAY_END_HOUR) return null

    startHour = snapHourFloat(startHour, snapMins)
    startHour = Math.max(DAY_START_HOUR, Math.min(startHour, DAY_END_HOUR - snapMins / 60))

    const end = endIso ? parseISO(endIso) : new Date(start.getTime() + 60 * 60 * 1000)
    let endHour = end.getHours() + end.getMinutes() / 60 + end.getSeconds() / 3600
    endHour = snapHourFloat(endHour, snapMins)
    endHour = Math.max(startHour + snapMins / 60, Math.min(endHour, DAY_END_HOUR))

    let leftPct = ((startHour - DAY_START_HOUR) / TOTAL_HOURS) * 100
    let widthPct = ((endHour - startHour) / TOTAL_HOURS) * 100
    widthPct = Math.max(widthPct, minSlotWidthPct)

    if (leftPct >= 100) return null
    if (leftPct + widthPct > 100) widthPct = 100 - leftPct

    return { leftPct, widthPct }
  } catch {
    return null
  }
}

export function calcPositionPct(startIso: string, snapMins: number = DEFAULT_SNAP_MINUTES): number | null {
  return calcSnappedTimelineLayout(startIso, null, snapMins)?.leftPct ?? null
}

export function calcWidthPct(startIso: string, endIso: string | null, snapMins: number = DEFAULT_SNAP_MINUTES): number {
  return calcSnappedTimelineLayout(startIso, endIso, snapMins)?.widthPct ?? MIN_SLOT_WIDTH_PCT
}

export function phaseDurationMs(phase: { scheduledStartAt: string | null; scheduledEndAt: string | null }): number {
  if (phase.scheduledStartAt && phase.scheduledEndAt) {
    try {
      const ms = parseISO(phase.scheduledEndAt).getTime() - parseISO(phase.scheduledStartAt).getTime()
      if (ms > 0) return ms
    } catch {
      /* fall through */
    }
  }
  return 60 * 60 * 1000
}

/** Map horizontal position (0–1) on the day row to ISO start/end on `dateStr` (yyyy-MM-dd). */
export function pctToScheduleTimes(
  pct: number,
  dateStr: string,
  durationMs: number,
  snapMins: number = DEFAULT_SNAP_MINUTES,
): { scheduledStartAt: string; scheduledEndAt: string } {
  const clamped = Math.max(0, Math.min(1, pct))
  const hourFloat = DAY_START_HOUR + clamped * TOTAL_HOURS
  let hours = Math.floor(hourFloat)
  let minutes = Math.round(((hourFloat - hours) * 60) / snapMins) * snapMins
  if (minutes >= 60) {
    hours += 1
    minutes = 0
  }
  hours = Math.min(hours, DAY_END_HOUR - 1)

  // Build a local-time Date so the resulting ISO string correctly represents
  // the intended hour in the user's timezone (not UTC).
  const [year, month, day] = dateStr.split('-').map(Number)
  const startDate = new Date(year, month - 1, day, hours, minutes, 0, 0)
  const end = new Date(startDate.getTime() + durationMs)
  return { scheduledStartAt: startDate.toISOString(), scheduledEndAt: end.toISOString() }
}

/** Pointer X → fraction along timeline row (uses row bounding rect). */
export function pointerPctInRow(clientX: number, rowRect: DOMRect | { left: number; width: number }): number {
  return (clientX - rowRect.left) / rowRect.width
}

/** Convert a timeline fraction (0–1) to a snapped end-time ISO string on the given date. */
export function pctToEndTimeIso(
  pct: number,
  dateStr: string,
  snapMins: number = DEFAULT_SNAP_MINUTES,
): string {
  const clamped = Math.max(0, Math.min(1, pct))
  const hourFloat = DAY_START_HOUR + clamped * TOTAL_HOURS
  let hours = Math.floor(hourFloat)
  let minutes = Math.round(((hourFloat - hours) * 60) / snapMins) * snapMins
  if (minutes >= 60) {
    hours += 1
    minutes = 0
  }
  hours = Math.min(hours, DAY_END_HOUR)
  const [y, m, d] = dateStr.split('-').map(Number)
  return new Date(y, m - 1, d, hours, minutes, 0, 0).toISOString()
}
