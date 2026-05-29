'use client'

import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { useTranslations } from 'next-intl'
import { Loader2, MapPin } from 'lucide-react'
import { loadGoogleMapsApi } from '@/lib/utils/googleMaps'
import { useUpdateProject } from '@/lib/queries/useProjects'
import type {
  GeofenceEvent,
  PhaseTimeSessionItem,
} from '@/lib/queries/useTimeTracking'

const MIN_RADIUS_M = 50
const MAX_RADIUS_M = 500
const RADIUS_STEP_M = 25

interface GeofenceMapProps {
  projectId: string
  projectGeofenceRadiusM: number
  session: PhaseTimeSessionItem | undefined
  /** Geofence events from the session timeline; rendered on top of the
   *  anchor circle as small markers. Already filtered to ENTER/EXIT in the
   *  decimated form so the map stays readable on long sessions. */
  geofenceEvents: GeofenceEvent[]
}

const DECIMATE_TO = 200

/**
 * Map with the geofence anchor, its radius (Circle), the trail of pings/
 * geofence events, and a "Open in Google Maps" deep link. Falls back to a
 * static info card if the API key isn't configured (no map at all is worse
 * than a clean "configure GOOGLE_MAPS_API_KEY" hint).
 */
export function GeofenceMap({
  projectId,
  projectGeofenceRadiusM,
  session,
  geofenceEvents,
}: GeofenceMapProps) {
  const t = useTranslations('phaseTimePanel')
  const tLocation = useTranslations('editLocation')
  const updateProject = useUpdateProject(projectId)
  const apiKey = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''
  const mapNodeRef = useRef<HTMLDivElement | null>(null)
  const mapRef = useRef<google.maps.Map | null>(null)
  const circleRef = useRef<google.maps.Circle | null>(null)
  const anchorMarkerRef = useRef<google.maps.Marker | null>(null)
  const pingMarkersRef = useRef<google.maps.Marker[]>([])
  const [ready, setReady] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [radiusM, setRadiusM] = useState(projectGeofenceRadiusM)
  const pendingSaveRef = useRef<number | null>(null)

  useEffect(() => {
    setRadiusM(projectGeofenceRadiusM)
  }, [projectGeofenceRadiusM])

  const saveRadius = useCallback(
    (nextRadius: number) => {
      if (nextRadius === projectGeofenceRadiusM) return
      pendingSaveRef.current = nextRadius
      updateProject.mutate(
        { geofenceRadiusM: nextRadius },
        {
          onSettled: () => {
            if (pendingSaveRef.current === nextRadius) {
              pendingSaveRef.current = null
            }
          },
        },
      )
    },
    [projectGeofenceRadiusM, updateProject],
  )

  // Decimate events client-side. Heavy sessions can ship thousands of
  // points — markers don't render well at that scale, so we keep the first
  // and last and uniformly thin the middle.
  const decimatedEvents = useMemo(
    () => decimate(geofenceEvents, DECIMATE_TO),
    [geofenceEvents],
  )

  // ---- mount map ----
  useEffect(() => {
    if (!apiKey || !mapNodeRef.current || !session) return
    let cancelled = false
    loadGoogleMapsApi(apiKey, ['geometry'])
      .then((google) => {
        if (cancelled || !mapNodeRef.current) return
        const center = {
          lat: session.anchorLatitude,
          lng: session.anchorLongitude,
        }
        const map = new google.maps.Map(mapNodeRef.current, {
          center,
          zoom: 17,
          mapTypeControl: false,
          streetViewControl: false,
          fullscreenControl: false,
          clickableIcons: false,
        })
        mapRef.current = map
        anchorMarkerRef.current = new google.maps.Marker({
          map,
          position: center,
          title: t('anchor'),
        })
        circleRef.current = new google.maps.Circle({
          map,
          center,
          radius: radiusM,
          strokeColor: '#14B8C8',
          strokeOpacity: 0.6,
          strokeWeight: 1.5,
          fillColor: '#14B8C8',
          fillOpacity: 0.12,
        })
        setReady(true)
      })
      .catch(() => {
        if (!cancelled) setError(t('mapLoadError'))
      })
    return () => {
      cancelled = true
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [apiKey, session?.id])

  // ---- re-paint anchor / radius when session changes ----
  useEffect(() => {
    const map = mapRef.current
    if (!map || !session) return
    const center = {
      lat: session.anchorLatitude,
      lng: session.anchorLongitude,
    }
    anchorMarkerRef.current?.setPosition(center)
    circleRef.current?.setCenter(center)
    circleRef.current?.setRadius(radiusM)
    map.panTo(center)
  }, [session?.id, session?.anchorLatitude, session?.anchorLongitude, radiusM])

  // ---- paint events ----
  useEffect(() => {
    const map = mapRef.current
    if (!map || !window.google?.maps) return
    pingMarkersRef.current.forEach((m) => m.setMap(null))
    pingMarkersRef.current = []
    if (decimatedEvents.length === 0) return
    for (const ev of decimatedEvents) {
      const m = new window.google.maps.Marker({
        map,
        position: { lat: ev.latitude, lng: ev.longitude },
        icon: pinIconFor(ev.kind),
        title: `${ev.kind} • ${new Date(ev.occurredAt).toLocaleString()}`,
      })
      pingMarkersRef.current.push(m)
    }
  }, [decimatedEvents])

  if (!session) return null

  if (!apiKey) {
    return (
      <div className="rounded-md border border-dashed border-border bg-surface-hover/50 p-4 text-sm text-text-secondary">
        <div className="font-medium text-text-primary mb-1 flex items-center gap-2">
          <MapPin className="w-4 h-4 text-accent" />
          {t('mapMissingApiKey')}
        </div>
        <p className="text-xs leading-relaxed">
          {t('mapMissingApiKeyHint')}
        </p>
        <FallbackCoords session={session} />
      </div>
    )
  }

  return (
    <div className="space-y-2">
      <div className="flex items-center justify-between gap-2 flex-wrap">
        <h4 className="text-text-primary font-semibold text-sm">
          {t('mapTitle')}
        </h4>
        <a
          href={`https://www.google.com/maps?q=${session.anchorLatitude},${session.anchorLongitude}`}
          target="_blank"
          rel="noopener noreferrer"
          className="text-accent text-xs hover:underline"
        >
          {t('mapOpenExternal')}
        </a>
      </div>
      <div className="relative rounded-md overflow-hidden border border-border bg-surface-hover h-64">
        <div ref={mapNodeRef} className="w-full h-full" />
        {!ready && !error && (
          <div className="absolute inset-0 flex items-center justify-center text-sm text-text-secondary bg-surface/70 backdrop-blur-sm">
            {t('mapLoading')}
          </div>
        )}
        {error && (
          <div className="absolute inset-0 flex items-center justify-center text-sm text-error">
            {error}
          </div>
        )}
      </div>
      <div className="space-y-1">
        <div className="flex items-center gap-2">
          <label className="text-xs text-text-secondary shrink-0">
            {tLocation('geofenceRadiusLabel')}
          </label>
          <input
            type="range"
            min={MIN_RADIUS_M}
            max={MAX_RADIUS_M}
            step={RADIUS_STEP_M}
            value={radiusM}
            onChange={(e) => setRadiusM(parseInt(e.target.value, 10))}
            onPointerUp={(e) =>
              saveRadius(parseInt((e.target as HTMLInputElement).value, 10))
            }
            onBlur={(e) =>
              saveRadius(parseInt(e.target.value, 10))
            }
            onKeyUp={(e) => {
              if (e.key === 'Enter' || e.key === ' ') {
                saveRadius(parseInt((e.target as HTMLInputElement).value, 10))
              }
            }}
            disabled={updateProject.isPending}
            className="flex-1 accent-accent disabled:opacity-40"
            aria-label={tLocation('geofenceRadiusLabel')}
          />
          <span className="text-sm text-text-primary w-16 text-right tabular-nums shrink-0">
            {radiusM} m
          </span>
          {updateProject.isPending && (
            <Loader2 className="w-3.5 h-3.5 text-text-disabled animate-spin shrink-0" />
          )}
        </div>
        <p className="text-[11px] text-text-disabled">
          {tLocation('geofenceHint')}
        </p>
        <p className="text-[11px] text-text-disabled">
          {t('mapCaption', {
            radius: radiusM,
            eventCount: decimatedEvents.length,
            totalEvents: geofenceEvents.length,
          })}
          {session.anchorRadiusM !== radiusM && (
            <>
              {' '}
              {t('mapSessionRadiusNote', { sessionRadius: session.anchorRadiusM })}
            </>
          )}
        </p>
      </div>
    </div>
  )
}

function FallbackCoords({ session }: { session: PhaseTimeSessionItem }) {
  return (
    <p className="mt-2 text-xs font-mono tabular-nums text-text-secondary">
      {session.anchorLatitude.toFixed(6)}, {session.anchorLongitude.toFixed(6)} ·{' '}
      r={session.anchorRadiusM}m
    </p>
  )
}

function pinIconFor(kind: GeofenceEvent['kind']): google.maps.Symbol {
  const color =
    kind === 'EXIT' ? '#F59E0B' : kind === 'ENTER' ? '#22C55E' : '#94A3B8'
  return {
    path: window.google.maps.SymbolPath.CIRCLE,
    scale: kind === 'DWELL' || kind === 'OUTSIDE_SAMPLE' ? 3 : 5,
    fillColor: color,
    fillOpacity: 0.85,
    strokeColor: '#0B5C6B',
    strokeWeight: 1,
  }
}

function decimate<T>(arr: T[], target: number): T[] {
  if (arr.length <= target) return arr
  const step = arr.length / target
  const out: T[] = []
  for (let i = 0; i < target; i++) {
    out.push(arr[Math.floor(i * step)])
  }
  if (out[out.length - 1] !== arr[arr.length - 1]) out.push(arr[arr.length - 1])
  return out
}
