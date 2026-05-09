'use client'

import { useEffect, useMemo, useRef, useState } from 'react'
import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Input } from '@/components/ui/Input'
import { useWorkerLocations } from '@/lib/queries/useWorkerLocations'
import { loadGoogleMapsApi } from '@/lib/utils/googleMaps'
import { buildWorkerMapMarkerIcon } from '@/lib/utils/workerMapMarkerIcon'

export default function MapPageClient() {
  const t = useTranslations('map')
  const apiKey = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''
  const [availability, setAvailability] = useState<'all' | 'available' | 'occupied'>('all')
  const [search, setSearch] = useState('')
  const mapNodeRef = useRef<HTMLDivElement | null>(null)
  const mapRef = useRef<google.maps.Map | null>(null)
  const markersRef = useRef<google.maps.Marker[]>([])

  const { data, isLoading, isError } = useWorkerLocations()

  const workers = useMemo(() => {
    const source = data ?? []
    return source.filter((w) => {
      const matchSearch =
        !search ||
        w.user.name.toLowerCase().includes(search.toLowerCase()) ||
        w.user.email.toLowerCase().includes(search.toLowerCase())
      const matchAvailability =
        availability === 'all' ||
        (availability === 'available' && w.available) ||
        (availability === 'occupied' && !w.available)
      return matchSearch && matchAvailability
    })
  }, [availability, data, search])

  useEffect(() => {
    if (!apiKey || !mapNodeRef.current) return
    loadGoogleMapsApi(apiKey)
      .then(() => {
        if (!mapNodeRef.current || mapRef.current) return
        mapRef.current = new window.google!.maps.Map(mapNodeRef.current, {
          center: { lat: -14.235, lng: -51.9253 },
          zoom: 4,
          mapTypeControl: false,
          streetViewControl: false,
        })
      })
      .catch(() => {})
  }, [apiKey])

  useEffect(() => {
    const map = mapRef.current
    if (!map || !window.google?.maps) return

    let cancelled = false

    markersRef.current.forEach((m) => m.setMap(null))
    markersRef.current = []

    const placed: google.maps.Marker[] = []

    const run = async () => {
      const withLoc = workers.filter((w) => !!w.location)
      const bounds = new window.google.maps.LatLngBounds()

      for (const w of withLoc) {
        const iconUrl = await buildWorkerMapMarkerIcon(
          w.user.avatarUrl,
          w.user.name,
          44,
        )
        if (cancelled) return

        const marker = new window.google!.maps.Marker({
          map,
          position: { lat: w.location!.latitude, lng: w.location!.longitude },
          title: w.user.name,
          icon: {
            url: iconUrl,
            scaledSize: new window.google.maps.Size(44, 44),
            anchor: new window.google.maps.Point(22, 22),
          },
        })
        const info = new window.google!.maps.InfoWindow({
          content: `
            <div style="min-width:180px">
              <strong>${w.user.name}</strong><br/>
              <span>${w.user.email}</span><br/>
              <span>${t('status')}: ${w.available ? t('available') : t('occupied')}</span><br/>
              <span>${t('lastSeen')}: ${new Date(w.location!.capturedAt).toLocaleString()}</span>
            </div>
          `,
        })
        marker.addListener('click', () => info.open(map, marker))
        placed.push(marker)
        bounds.extend(marker.getPosition()!)
      }

      if (cancelled) return

      markersRef.current = placed

      if (!bounds.isEmpty()) {
        map.fitBounds(bounds, 64)
      }
    }

    void run()

    return () => {
      cancelled = true
    }
  }, [t, workers])

  return (
    <>
      <Header title={t('title')} />
      <div className="p-6 space-y-4">
        <Card className="flex flex-col gap-3 sm:flex-row sm:items-center">
          <Input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={t('searchPlaceholder')}
            className="sm:max-w-sm"
          />
          <select
            className="rounded-input border border-border bg-surface px-3 py-2 text-sm text-text-primary"
            value={availability}
            onChange={(e) => setAvailability(e.target.value as typeof availability)}
          >
            <option value="all">{t('filterAll')}</option>
            <option value="available">{t('filterAvailable')}</option>
            <option value="occupied">{t('filterOccupied')}</option>
          </select>
          <div className="text-sm text-text-secondary sm:ml-auto">
            {t('workersCount', { count: workers.length })}
          </div>
        </Card>

        {!apiKey ? (
          <Card>{t('missingApiKey')}</Card>
        ) : isError ? (
          <Card>{t('loadError')}</Card>
        ) : isLoading ? (
          <Card>{t('loading')}</Card>
        ) : (
          <Card padding={false} className="overflow-hidden">
            <div ref={mapNodeRef} className="h-[70vh] w-full bg-surface-hover" />
          </Card>
        )}
      </div>
    </>
  )
}
