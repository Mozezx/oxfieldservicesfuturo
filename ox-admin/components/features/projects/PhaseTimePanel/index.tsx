'use client'

import { useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import { Clock4, ChevronDown, AlertCircle, FileText } from 'lucide-react'
import { Link } from '@/i18n/navigation'
import { Skeleton } from '@/components/ui/Skeleton'
import { useProject } from '@/lib/queries/useProjects'
import {
  usePhaseSessions,
  usePhaseTimeSummary,
  useSessionTimeline,
} from '@/lib/queries/useTimeTracking'
import { TimeStatsCard } from './TimeStatsCard'
import { SegmentTimeline } from './SegmentTimeline'
import { GeofenceMap } from './GeofenceMap'
import { ExportButton } from './ExportButton'
import { formatLocalDateTime } from './formatTime'

interface PhaseTimePanelProps {
  phaseId: string
  phaseName: string
  projectId: string
  assignedWorkerId?: string | null
  assignedWorker?: { id: string; user: { name: string; avatarUrl?: string | null } } | null
}

/**
 * Admin-side panel: total time + segment timeline + geofence map + export.
 * Sessions dropdown defaults to the most recent — a phase that was started,
 * abandoned, then started again later has multiple. Lazy in the sense that
 * the timeline query only fires once a session is selected.
 */
export function PhaseTimePanel({ phaseId, phaseName, projectId, assignedWorkerId, assignedWorker }: PhaseTimePanelProps) {
  const t = useTranslations('phaseTimePanel')

  const projectQuery = useProject(projectId)
  const summaryQuery = usePhaseTimeSummary(phaseId)
  const sessionsQuery = usePhaseSessions(phaseId)
  const sessions = sessionsQuery.data ?? []
  const projectGeofenceRadiusM = projectQuery.data?.geofenceRadiusM ?? 200

  const [selectedSessionId, setSelectedSessionId] = useState<string | undefined>(
    undefined,
  )
  const effectiveSessionId = selectedSessionId ?? sessions[0]?.id
  const selectedSession = useMemo(
    () => sessions.find((s) => s.id === effectiveSessionId),
    [sessions, effectiveSessionId],
  )
  const timelineQuery = useSessionTimeline(effectiveSessionId)

  const loading = summaryQuery.isLoading || sessionsQuery.isLoading
  const hasError = summaryQuery.isError || sessionsQuery.isError

  return (
    <section className="space-y-4">
      <header className="flex items-center justify-between gap-3 flex-wrap">
        <div className="flex items-center gap-2 min-w-0">
          <Clock4 className="w-4 h-4 text-accent shrink-0" />
          <h3 className="text-text-primary font-semibold text-sm truncate">
            {t('title', { phase: phaseName })}
          </h3>
        </div>
        <div className="flex items-center gap-2 flex-wrap">
          {sessions.length > 1 && (
            <SessionPicker
              sessions={sessions}
              value={effectiveSessionId}
              onChange={setSelectedSessionId}
            />
          )}
          <Link
            href={`/invoices/new?project=${encodeURIComponent(projectId)}&phase=${encodeURIComponent(phaseId)}`}
            className="inline-flex items-center gap-1.5 rounded-md border border-border bg-surface px-3 py-1.5 text-sm text-text-secondary hover:text-text-primary hover:bg-surface-hover transition-colors"
          >
            <FileText className="w-4 h-4 shrink-0" />
            {t('sendInvoice')}
          </Link>
          <ExportButton
            phaseId={phaseId}
            phaseName={phaseName}
            session={selectedSession}
            geofenceEvents={timelineQuery.data?.geofenceEvents ?? []}
          />
        </div>
      </header>

      {hasError && (
        <div className="rounded-md border border-error/30 bg-error/5 p-3 text-sm text-error flex items-start gap-2">
          <AlertCircle className="w-4 h-4 shrink-0 mt-0.5" />
          <span>{t('loadError')}</span>
        </div>
      )}

      <TimeStatsCard
        summary={summaryQuery.data}
        sessions={sessions}
        loading={loading}
        projectId={projectId}
        phaseId={phaseId}
        assignedWorkerId={assignedWorkerId}
        assignedWorker={assignedWorker}
      />

      {sessions.length === 0 && !loading && !hasError && (
        <div className="rounded-md border border-dashed border-border bg-surface-hover/40 p-6 text-center text-sm text-text-secondary">
          {t('noSessions')}
        </div>
      )}

      {selectedSession && (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
          <div className="rounded-md border border-border bg-surface p-3">
            {timelineQuery.isLoading ? (
              <Skeleton className="h-24 w-full" />
            ) : (
              <SegmentTimeline session={selectedSession} />
            )}
          </div>
          <div className="rounded-md border border-border bg-surface p-3">
            <GeofenceMap
              projectId={projectId}
              projectGeofenceRadiusM={projectGeofenceRadiusM}
              session={selectedSession}
              geofenceEvents={timelineQuery.data?.geofenceEvents ?? []}
            />
          </div>
        </div>
      )}
    </section>
  )
}

function SessionPicker({
  sessions,
  value,
  onChange,
}: {
  sessions: { id: string; openedAt: string; status: string }[]
  value: string | undefined
  onChange: (id: string) => void
}) {
  const t = useTranslations('phaseTimePanel')
  return (
    <div className="relative">
      <select
        value={value ?? ''}
        onChange={(e) => onChange(e.target.value)}
        aria-label={t('sessionPicker')}
        className="appearance-none rounded-md border border-border bg-surface pl-3 pr-8 py-1.5 text-sm text-text-primary focus:outline-none focus:ring-2 focus:ring-accent"
      >
        {sessions.map((s) => (
          <option key={s.id} value={s.id}>
            {formatLocalDateTime(s.openedAt)} · {s.status}
          </option>
        ))}
      </select>
      <ChevronDown className="absolute right-2 top-1/2 -translate-y-1/2 w-3.5 h-3.5 text-text-disabled pointer-events-none" />
    </div>
  )
}
