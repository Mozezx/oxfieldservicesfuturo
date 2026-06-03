'use client'

import { MarkerClusterer } from '@googlemaps/markerclusterer'
import { ChevronDown, ChevronUp, SlidersHorizontal, X, Check, Circle } from 'lucide-react'
import { useEffect, useMemo, useRef, useState, useCallback } from 'react'
import { useLocale, useTranslations } from 'next-intl'
import { useMutation, useQueryClient } from '@tanstack/react-query'
import { Input } from '@/components/ui/Input'
import { useMapProjects } from '@/lib/queries/useProjects'
import { useWorkerLocations } from '@/lib/queries/useWorkerLocations'
import { loadGoogleMapsApi } from '@/lib/utils/googleMaps'
import { buildProjectMapMarkerIcon } from '@/lib/utils/projectMapMarkerIcon'
import { spreadMapMarkerPositions } from '@/lib/utils/spreadMapMarkerPositions'
import { buildWorkerClusterIcon } from '@/lib/utils/workerMapClusterIcon'
import { buildWorkerMapMarkerIcon } from '@/lib/utils/workerMapMarkerIcon'
import api from '@/lib/api'

type WorkerFilter = 'all' | 'available' | 'occupied' | 'in_execution'
type ProjectFilter = 'all' | 'in_execution'

interface SelectedProjectGeofence {
  id: string
  title: string
  lat: number
  lng: number
  radius: number
}

function useUpdateGeofence() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async ({ id, geofenceRadiusM }: { id: string; geofenceRadiusM: number }) => {
      const { data } = await api.patch(`/projects/${id}`, { geofenceRadiusM })
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['projects'] })
    },
  })
}

function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
}

export default function MapPageClient() {
  const t = useTranslations('map')
  const tStatus = useTranslations('projects.statusFilter')
  const locale = useLocale()
  const apiKey = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''

  const [search, setSearch] = useState('')
  const [showWorkers, setShowWorkers] = useState(true)
  const [showProjects, setShowProjects] = useState(true)
  const [workerFilter, setWorkerFilter] = useState<WorkerFilter>('all')
  const [projectFilter, setProjectFilter] = useState<ProjectFilter>('all')
  const [filtersOpen, setFiltersOpen] = useState(false)

  const mapNodeRef = useRef<HTMLDivElement | null>(null)
  const mapRef = useRef<google.maps.Map | null>(null)
  const markersRef = useRef<google.maps.Marker[]>([])
  const clustererRef = useRef<MarkerClusterer | null>(null)
  const activeInfoRef = useRef<google.maps.InfoWindow | null>(null)
  const geofenceCircleRef = useRef<google.maps.Circle | null>(null)

  const [selectedGeofence, setSelectedGeofence] = useState<SelectedProjectGeofence | null>(null)
  const [geofenceDraft, setGeofenceDraft] = useState(200)
  const updateGeofence = useUpdateGeofence()

  const {
    data: workerData,
    isLoading: workersLoading,
    isError: workersError,
  } = useWorkerLocations()
  const {
    data: projectData,
    isLoading: projectsLoading,
    isError: projectsError,
  } = useMapProjects()

  const workers = useMemo(() => {
    if (!showWorkers) return []
    const source = workerData ?? []
    const q = search.trim().toLowerCase()

    return source.filter((w) => {
      const matchSearch =
        !q ||
        w.user.name.toLowerCase().includes(q) ||
        w.user.email.toLowerCase().includes(q) ||
        w.activeExecution?.projectTitle.toLowerCase().includes(q) ||
        w.activeExecution?.phaseName.toLowerCase().includes(q)

      const matchFilter =
        workerFilter === 'all' ||
        (workerFilter === 'available' && w.available) ||
        (workerFilter === 'occupied' && !w.available) ||
        (workerFilter === 'in_execution' && !!w.activeExecution)

      return matchSearch && matchFilter
    })
  }, [showWorkers, workerData, search, workerFilter])

  const projects = useMemo(() => {
    if (!showProjects) return []
    const source = projectData ?? []
    const q = search.trim().toLowerCase()

    return source.filter((p) => {
      if (p.latitude == null || p.longitude == null) return false

      const matchSearch =
        !q ||
        p.title.toLowerCase().includes(q) ||
        p.location.toLowerCase().includes(q) ||
        p.client.name.toLowerCase().includes(q)

      const matchFilter =
        projectFilter === 'all' ||
        (projectFilter === 'in_execution' && p.status === 'in_execution')

      return matchSearch && matchFilter
    })
  }, [showProjects, projectData, search, projectFilter])

  const isLoading = workersLoading || projectsLoading
  const isError = workersError || projectsError

  const openGeofencePanel = useCallback((proj: { id: string; title: string; latitude: number; longitude: number; geofenceRadiusM?: number | null }) => {
    const radius = proj.geofenceRadiusM ?? 200
    setSelectedGeofence({ id: proj.id, title: proj.title, lat: proj.latitude, lng: proj.longitude, radius })
    setGeofenceDraft(radius)
    if (mapRef.current && window.google?.maps) {
      geofenceCircleRef.current?.setMap(null)
      geofenceCircleRef.current = new window.google.maps.Circle({
        map: mapRef.current,
        center: { lat: proj.latitude, lng: proj.longitude },
        radius,
        fillColor: '#4f46e5',
        fillOpacity: 0.12,
        strokeColor: '#4f46e5',
        strokeWeight: 2,
        strokeOpacity: 0.6,
        clickable: false,
      })
    }
  }, [])

  const closeGeofencePanel = useCallback(() => {
    geofenceCircleRef.current?.setMap(null)
    geofenceCircleRef.current = null
    setSelectedGeofence(null)
  }, [])

  useEffect(() => {
    if (!apiKey || !mapNodeRef.current) return
    loadGoogleMapsApi(apiKey, ['places'])
      .then(() => {
        if (!mapNodeRef.current || mapRef.current) return
        mapRef.current = new window.google!.maps.Map(mapNodeRef.current, {
          center: { lat: -14.235, lng: -51.9253 },
          zoom: 4,
          mapTypeControl: false,
          streetViewControl: false,
          fullscreenControl: true,
        })
      })
      .catch(() => {})
  }, [apiKey])

  useEffect(() => {
    const map = mapRef.current
    const node = mapNodeRef.current
    if (!map || !node || !window.google?.maps) return

    const resize = () => {
      window.google!.maps.event.trigger(map, 'resize')
    }

    resize()
    const observer = new ResizeObserver(resize)
    observer.observe(node)

    return () => observer.disconnect()
  }, [apiKey, isLoading, isError])

  useEffect(() => {
    const map = mapRef.current
    if (!map || !window.google?.maps) return

    let cancelled = false

    clustererRef.current?.clearMarkers()
    clustererRef.current = null
    markersRef.current.forEach((m) => m.setMap(null))
    markersRef.current = []
    activeInfoRef.current?.close()
    activeInfoRef.current = null

    const placed: google.maps.Marker[] = []
    const clusterIconCache = new Map<number, string>()

    const attachMarker = (
      marker: google.maps.Marker,
      info: google.maps.InfoWindow,
      projGeo?: { id: string; title: string; latitude: number; longitude: number; geofenceRadiusM?: number | null },
    ) => {
      const bringToFront = () => {
        placed.forEach((m) => m.setZIndex(undefined))
        marker.setZIndex(window.google!.maps.Marker.MAX_ZINDEX + 1)
      }

      marker.addListener('mouseover', bringToFront)
      marker.addListener('click', () => {
        bringToFront()
        activeInfoRef.current?.close()
        activeInfoRef.current = info
        info.open(map, marker)
        if (projGeo) openGeofencePanel(projGeo)
      })

      placed.push(marker)
    }

    const run = async () => {
      const bounds = new window.google.maps.LatLngBounds()

      if (showProjects) {
        for (const project of projects) {
          const iconUrl = buildProjectMapMarkerIcon(project.title, 44)
          if (cancelled) return

          const marker = new window.google!.maps.Marker({
            position: { lat: project.latitude!, lng: project.longitude! },
            title: project.title,
            icon: {
              url: iconUrl,
              scaledSize: new window.google.maps.Size(44, 44),
              anchor: new window.google.maps.Point(22, 22),
            },
            optimized: false,
            zIndex: window.google!.maps.Marker.MAX_ZINDEX - 10,
          })

          const statusLabel = tStatus.has(project.status as never)
            ? tStatus(project.status as never)
            : project.status

          const info = new window.google!.maps.InfoWindow({
            content: `
              <div style="min-width:200px">
                <strong>${escapeHtml(project.title)}</strong><br/>
                <span>${escapeHtml(t('projectClient'))}: ${escapeHtml(project.client.name)}</span><br/>
                <span>${escapeHtml(t('projectAddress'))}: ${escapeHtml(project.location)}</span><br/>
                <span>${escapeHtml(t('status'))}: ${escapeHtml(statusLabel)}</span><br/>
                <a href="/${locale}/projects/${project.id}" style="margin-top:6px;display:inline-block;color:#4f46e5">
                  ${escapeHtml(t('viewProject'))} →
                </a>
              </div>
            `,
          })

          attachMarker(marker, info, { id: project.id, title: project.title, latitude: project.latitude!, longitude: project.longitude!, geofenceRadiusM: project.geofenceRadiusM ?? null })
          bounds.extend(marker.getPosition()!)
        }
      }

      if (showWorkers) {
        const withLoc = spreadMapMarkerPositions(
          workers.filter(
            (w): w is typeof w & { location: NonNullable<typeof w.location> } => !!w.location,
          ),
        )

        for (const w of withLoc) {
          const inExecution = !!w.activeExecution
          const iconUrl = await buildWorkerMapMarkerIcon(
            w.user.avatarUrl,
            w.user.name,
            44,
            { executionHighlight: inExecution },
          )
          if (cancelled) return

          const marker = new window.google!.maps.Marker({
            position: { lat: w.displayLocation.latitude, lng: w.displayLocation.longitude },
            title: w.user.name,
            icon: {
              url: iconUrl,
              scaledSize: new window.google.maps.Size(44, 44),
              anchor: new window.google.maps.Point(22, 22),
            },
            optimized: false,
          })

          const executionLines = inExecution
            ? `<span>${escapeHtml(t('executionProject'))}: ${escapeHtml(w.activeExecution!.projectTitle)}</span><br/>
               <span>${escapeHtml(t('executionPhase'))}: ${escapeHtml(w.activeExecution!.phaseName)}</span><br/>`
            : ''

          const info = new window.google!.maps.InfoWindow({
            content: `
              <div style="min-width:180px">
                <strong>${escapeHtml(w.user.name)}</strong><br/>
                <span>${escapeHtml(w.user.email)}</span><br/>
                ${executionLines}
                <span>${escapeHtml(t('status'))}: ${w.available ? escapeHtml(t('available')) : escapeHtml(t('occupied'))}</span><br/>
                <span>${escapeHtml(t('lastSeen'))}: ${new Date(w.location.capturedAt).toLocaleString()}</span>
              </div>
            `,
          })

          attachMarker(marker, info)
          bounds.extend(marker.getPosition()!)
        }
      }

      if (cancelled) return

      markersRef.current = placed

      if (placed.length > 0) {
        clustererRef.current = new MarkerClusterer({
          map,
          markers: placed,
          renderer: {
            render: (cluster) => {
              const { count, position } = cluster
              let iconUrl = clusterIconCache.get(count)
              if (!iconUrl) {
                iconUrl = buildWorkerClusterIcon(count)
                clusterIconCache.set(count, iconUrl)
              }
              return new window.google!.maps.Marker({
                position,
                icon: {
                  url: iconUrl,
                  scaledSize: new window.google.maps.Size(48, 48),
                  anchor: new window.google.maps.Point(24, 24),
                },
                zIndex: window.google!.maps.Marker.MAX_ZINDEX + count,
              })
            },
          },
          onClusterClick: (_, cluster, m) => {
            const clusterMarkers = cluster.markers ?? []
            if (clusterMarkers.length <= 1) return

            const clusterBounds = new window.google!.maps.LatLngBounds()
            clusterMarkers.forEach((clusterMarker) => {
              const pos =
                clusterMarker instanceof window.google!.maps.Marker
                  ? clusterMarker.getPosition()
                  : null
              if (pos) clusterBounds.extend(pos)
            })

            if (!clusterBounds.isEmpty()) {
              m.fitBounds(clusterBounds, 80)
            }
          },
        })
      }

      if (!bounds.isEmpty()) {
        map.fitBounds(bounds, 64)
      }
    }

    void run()

    return () => {
      cancelled = true
      clustererRef.current?.clearMarkers()
      clustererRef.current = null
      markersRef.current.forEach((m) => m.setMap(null))
      markersRef.current = []
      activeInfoRef.current?.close()
      activeInfoRef.current = null
      geofenceCircleRef.current?.setMap(null)
      geofenceCircleRef.current = null
    }
  }, [locale, projects, showProjects, showWorkers, t, tStatus, workers, openGeofencePanel])

  // Keep the circle radius in sync with the draft slider value
  useEffect(() => {
    geofenceCircleRef.current?.setRadius(geofenceDraft)
  }, [geofenceDraft])

  const statusMessage = !apiKey
    ? t('missingApiKey')
    : isError
      ? t('loadError')
      : isLoading
        ? t('loading')
        : null

  const workerSummary = t('workersCount', { count: workers.length })
  const projectSummary = t('projectsCount', { count: projects.length })

  return (
    <div className="relative min-h-0 flex-1 w-full overflow-hidden bg-surface-hover">
      <div ref={mapNodeRef} className="absolute inset-0 h-full w-full" aria-hidden={!!statusMessage} />

      <div className="pointer-events-none absolute inset-x-0 top-14 z-10 p-3 sm:top-0 sm:p-4">
        <div className="pointer-events-auto w-full max-w-md overflow-hidden rounded-card border border-border bg-surface/95 shadow-sm backdrop-blur-sm sm:w-1/3 sm:min-w-[240px]">
          <div className="flex items-center gap-2 border-b border-border px-3 py-2 sm:px-4">
            <SlidersHorizontal className="h-4 w-4 shrink-0 text-text-secondary" aria-hidden />
            <span className="min-w-0 flex-1 truncate text-sm font-medium text-text-primary">
              {t('filtersTitle')}
            </span>
            {!filtersOpen ? (
              <span className="truncate text-xs text-text-secondary">
                {t('summary', { workers: workerSummary, projects: projectSummary })}
              </span>
            ) : null}
            <button
              type="button"
              onClick={() => setFiltersOpen((open) => !open)}
              className="inline-flex min-h-8 min-w-8 shrink-0 items-center justify-center rounded-md text-text-secondary transition-colors hover:bg-surface-hover hover:text-text-primary focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent"
              aria-expanded={filtersOpen}
              aria-label={filtersOpen ? t('collapseFilters') : t('expandFilters')}
            >
              {filtersOpen ? (
                <ChevronUp className="h-4 w-4" aria-hidden />
              ) : (
                <ChevronDown className="h-4 w-4" aria-hidden />
              )}
            </button>
          </div>

          {filtersOpen ? (
            <div className="flex flex-col gap-3 p-3 sm:p-4">
              <Input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={t('searchPlaceholder')}
              />

              <div className="space-y-2">
                <p className="text-xs font-medium uppercase tracking-wide text-text-secondary">
                  {t('layersTitle')}
                </p>
                <label className="flex cursor-pointer items-center gap-2 text-sm text-text-primary">
                  <input
                    type="checkbox"
                    checked={showProjects}
                    onChange={(e) => setShowProjects(e.target.checked)}
                    className="rounded border-border text-accent focus:ring-accent"
                  />
                  <span className="inline-flex items-center gap-1.5">
                    <span className="h-2.5 w-2.5 rounded-full bg-amber-600" aria-hidden />
                    {t('layerProjects')}
                  </span>
                </label>
                <label className="flex cursor-pointer items-center gap-2 text-sm text-text-primary">
                  <input
                    type="checkbox"
                    checked={showWorkers}
                    onChange={(e) => setShowWorkers(e.target.checked)}
                    className="rounded border-border text-accent focus:ring-accent"
                  />
                  <span className="inline-flex items-center gap-1.5">
                    <span className="h-2.5 w-2.5 rounded-full bg-indigo-600" aria-hidden />
                    {t('layerWorkers')}
                  </span>
                </label>
              </div>

              {showWorkers ? (
                <div className="space-y-1.5">
                  <p className="text-xs font-medium uppercase tracking-wide text-text-secondary">
                    {t('workerFilterTitle')}
                  </p>
                  <select
                    className="w-full rounded-input border border-border bg-surface px-3 py-2 text-sm text-text-primary"
                    value={workerFilter}
                    onChange={(e) => setWorkerFilter(e.target.value as WorkerFilter)}
                  >
                    <option value="all">{t('filterAll')}</option>
                    <option value="in_execution">{t('filterInExecution')}</option>
                    <option value="available">{t('filterAvailable')}</option>
                    <option value="occupied">{t('filterOccupied')}</option>
                  </select>
                </div>
              ) : null}

              {showProjects ? (
                <div className="space-y-1.5">
                  <p className="text-xs font-medium uppercase tracking-wide text-text-secondary">
                    {t('projectFilterTitle')}
                  </p>
                  <select
                    className="w-full rounded-input border border-border bg-surface px-3 py-2 text-sm text-text-primary"
                    value={projectFilter}
                    onChange={(e) => setProjectFilter(e.target.value as ProjectFilter)}
                  >
                    <option value="all">{t('filterAll')}</option>
                    <option value="in_execution">{t('filterProjectsInExecution')}</option>
                  </select>
                </div>
              ) : null}

              <div className="space-y-1 border-t border-border pt-2 text-xs text-text-secondary">
                <p>{t('summary', { workers: workerSummary, projects: projectSummary })}</p>
                <p>{t('legendExecution')}</p>
              </div>
            </div>
          ) : null}
        </div>
      </div>

      {/* Geofence radius panel — appears when a project marker is clicked */}
      {selectedGeofence && (
        <div className="pointer-events-auto absolute bottom-6 left-1/2 z-20 w-full max-w-xs -translate-x-1/2 rounded-xl border border-border bg-surface/97 p-4 shadow-xl backdrop-blur-sm">
          <div className="mb-3 flex items-start gap-2">
            <Circle className="mt-0.5 h-4 w-4 shrink-0 text-accent" />
            <div className="min-w-0 flex-1">
              <p className="truncate text-sm font-semibold text-text-primary">{selectedGeofence.title}</p>
              <p className="text-xs text-text-secondary">Raio do geofence</p>
            </div>
            <button
              type="button"
              onClick={closeGeofencePanel}
              className="shrink-0 rounded-md p-1 text-text-disabled transition-colors hover:text-text-secondary"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          </div>

          <div className="flex items-center gap-3">
            <input
              type="range"
              min={50}
              max={1000}
              step={25}
              value={geofenceDraft}
              onChange={(e) => setGeofenceDraft(Number(e.target.value))}
              className="flex-1 accent-accent"
            />
            <span className="w-16 text-right text-sm font-medium tabular-nums text-text-primary">
              {geofenceDraft} m
            </span>
          </div>

          <div className="mt-3 flex gap-2">
            <button
              type="button"
              onClick={closeGeofencePanel}
              className="flex-1 rounded-btn border border-border py-1.5 text-xs text-text-secondary transition-colors hover:bg-surface-hover"
            >
              Cancelar
            </button>
            <button
              type="button"
              disabled={updateGeofence.isPending}
              onClick={() => {
                updateGeofence.mutate(
                  { id: selectedGeofence.id, geofenceRadiusM: geofenceDraft },
                  { onSuccess: () => closeGeofencePanel() },
                )
              }}
              className="flex flex-1 items-center justify-center gap-1.5 rounded-btn bg-accent py-1.5 text-xs font-medium text-white transition-colors hover:bg-accent-hover disabled:opacity-60"
            >
              <Check className="h-3.5 w-3.5" />
              {updateGeofence.isPending ? 'Salvando…' : 'Salvar raio'}
            </button>
          </div>
        </div>
      )}

      {statusMessage ? (
        <div className="absolute inset-0 z-20 flex items-center justify-center bg-content-bg/80 p-6">
          <p className="rounded-card border border-border bg-surface px-6 py-4 text-sm text-text-primary shadow-sm">
            {statusMessage}
          </p>
        </div>
      ) : null}
    </div>
  )
}
