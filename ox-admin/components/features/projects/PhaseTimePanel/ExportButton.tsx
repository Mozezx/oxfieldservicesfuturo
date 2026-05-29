'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { Download } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import type {
  GeofenceEvent,
  PhaseTimeSessionItem,
} from '@/lib/queries/useTimeTracking'
import { formatDurationMs } from './formatTime'

interface ExportButtonProps {
  phaseId: string
  phaseName: string
  session: PhaseTimeSessionItem | undefined
  geofenceEvents: GeofenceEvent[]
}

/**
 * CSV export of the segments + geofence events for a single session.
 * Until M10 ships a server-side `/time-tracking/export`, this is a pure
 * client-side dump of what's already on screen — good enough for "I need
 * the timesheet for invoicing right now". Anonymisation (workerId hash)
 * happens in M10.
 */
export function ExportButton({
  phaseId,
  phaseName,
  session,
  geofenceEvents,
}: ExportButtonProps) {
  const t = useTranslations('phaseTimePanel')
  const [busy, setBusy] = useState(false)

  function downloadCsv() {
    if (!session) return
    setBusy(true)
    try {
      const segRows = session.segments.map((s) => [
        'segment',
        s.id,
        s.startedAt,
        s.endedAt ?? '',
        s.startReason,
        s.endReason ?? '',
        s.durationMs != null
          ? (s.durationMs / 1000).toFixed(0)
          : s.endedAt
            ? (
                (new Date(s.endedAt).getTime() -
                  new Date(s.startedAt).getTime()) /
                1000
              ).toFixed(0)
            : '',
        s.startLatitude ?? '',
        s.startLongitude ?? '',
        s.endLatitude ?? '',
        s.endLongitude ?? '',
        formatDurationMs(s.durationMs),
      ])
      const evRows = geofenceEvents.map((ev) => [
        'geofence',
        ev.id,
        ev.occurredAt,
        '',
        ev.kind,
        '',
        '',
        ev.latitude,
        ev.longitude,
        '',
        '',
        `dist=${ev.distanceToAnchorM.toFixed(1)}m`,
      ])
      const header = [
        'kind',
        'id',
        'startedAt',
        'endedAt',
        'startReason',
        'endReason',
        'durationSec',
        'startLat',
        'startLng',
        'endLat',
        'endLng',
        'notes',
      ]
      const csv = [header, ...segRows, ...evRows]
        .map((row) =>
          row
            .map((cell) => {
              const s = String(cell ?? '')
              return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s
            })
            .join(','),
        )
        .join('\n')
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      const safeName = phaseName.toLowerCase().replace(/[^a-z0-9]+/g, '-').slice(0, 40)
      a.href = url
      a.download = `phase-${safeName || phaseId}-${session.id.slice(0, 8)}.csv`
      document.body.appendChild(a)
      a.click()
      a.remove()
      URL.revokeObjectURL(url)
    } finally {
      setBusy(false)
    }
  }

  return (
    <Button
      type="button"
      variant="secondary"
      size="sm"
      onClick={downloadCsv}
      disabled={!session || busy}
    >
      <Download className="w-4 h-4" />
      {t('exportCsv')}
    </Button>
  )
}
