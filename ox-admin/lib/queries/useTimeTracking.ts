import { useQuery } from '@tanstack/react-query'
import api from '../api'

/** Wire-level enum mirrors of `PhaseTimeSegmentReason` and `GeofenceEventKind`. */
export type PhaseTimeSegmentReason =
  | 'MANUAL_START'
  | 'MANUAL_RESUME'
  | 'GEOFENCE_ENTER'
  | 'MANUAL_PAUSE'
  | 'GEOFENCE_EXIT'
  | 'APP_TERMINATED'
  | 'PHASE_CLOSED'
  | 'ASSIGNMENT_REMOVED'

export type GeofenceEventKind = 'ENTER' | 'EXIT' | 'DWELL' | 'OUTSIDE_SAMPLE'

export type PhaseTimeSessionStatus = 'ACTIVE' | 'CLOSED' | 'ABANDONED'

export interface PhaseTimeSummary {
  totalActiveMs: number
  isRunning: boolean
  currentSegmentStartedAt: string | null
  geofencePauseCount: number
}

export interface PhaseTimeSegment {
  id: string
  sessionId: string
  startedAt: string
  startReason: PhaseTimeSegmentReason
  endedAt: string | null
  endReason: PhaseTimeSegmentReason | null
  durationMs: number | null
  startLatitude: number | null
  startLongitude: number | null
  startAccuracyM: number | null
  endLatitude: number | null
  endLongitude: number | null
  endAccuracyM: number | null
}

export interface PhaseTimeSessionItem {
  id: string
  phaseId: string
  workerId: string
  status: PhaseTimeSessionStatus
  anchorLatitude: number
  anchorLongitude: number
  anchorRadiusM: number
  totalActiveMs: number
  openedAt: string
  closedAt: string | null
  segments: PhaseTimeSegment[]
  worker?: {
    id: string
    user?: { id: string; name: string; avatarUrl?: string | null }
  } | null
  _count?: { geofenceEvents: number; locationPings: number }
}

export interface GeofenceEvent {
  id: string
  sessionId: string
  kind: GeofenceEventKind
  latitude: number
  longitude: number
  accuracyM: number | null
  distanceToAnchorM: number
  occurredAt: string
  receivedAt: string
}

export interface SessionTimelinePayload {
  segments: PhaseTimeSegment[]
  geofenceEvents: GeofenceEvent[]
}

/**
 * Polls the phase summary on a 5s cadence while running and 15s while idle.
 * The idle interval matters because the worker app may *start* a fresh
 * session at any moment (e.g., right after admin reassigns the phase) and
 * without this slower poll the admin would never notice the transition
 * idle → running until they manually refresh.
 */
export function usePhaseTimeSummary(phaseId: string | undefined) {
  return useQuery({
    queryKey: ['time-tracking', 'phase-summary', phaseId],
    enabled: !!phaseId,
    queryFn: async (): Promise<PhaseTimeSummary> => {
      const { data } = await api.get(`/time-tracking/phases/${phaseId}/time-summary`)
      return data as PhaseTimeSummary
    },
    refetchInterval: (q) => (q.state.data?.isRunning ? 5_000 : 15_000),
    refetchOnWindowFocus: true,
  })
}

/**
 * Sessions list drives the per-worker dropdown in TimeStatsCard. We poll on
 * a 15s cadence so a newly-started session by another worker (e.g., after a
 * reassignment) appears in the dropdown without a page refresh.
 */
export function usePhaseSessions(phaseId: string | undefined) {
  return useQuery({
    queryKey: ['time-tracking', 'phase-sessions', phaseId],
    enabled: !!phaseId,
    queryFn: async (): Promise<PhaseTimeSessionItem[]> => {
      const { data } = await api.get(`/time-tracking/phases/${phaseId}/sessions`)
      return (Array.isArray(data) ? data : []) as PhaseTimeSessionItem[]
    },
    refetchInterval: 15_000,
    refetchOnWindowFocus: true,
  })
}

export function useSessionTimeline(sessionId: string | undefined) {
  return useQuery({
    queryKey: ['time-tracking', 'session-timeline', sessionId],
    enabled: !!sessionId,
    queryFn: async (): Promise<SessionTimelinePayload> => {
      const { data } = await api.get(`/time-tracking/sessions/${sessionId}/timeline`)
      return data as SessionTimelinePayload
    },
  })
}
