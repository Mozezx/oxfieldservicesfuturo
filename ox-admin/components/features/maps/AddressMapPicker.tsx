'use client'

import { useEffect, useRef, useState } from 'react'
import { useTranslations } from 'next-intl'
import { MapPin, Crosshair, AlertCircle, Loader2 } from 'lucide-react'
import { loadGoogleMapsApi } from '@/lib/utils/googleMaps'

export interface AddressMapValue {
  /** Endereço formatado (string a guardar no campo `Project.location`). */
  address: string
  latitude?: number
  longitude?: number
}

const DEFAULT_CENTER = { lat: -14.235, lng: -51.9253 }
const DEFAULT_ZOOM = 4
const PINNED_ZOOM = 17

/**
 * Input de endereço com Google Places Autocomplete.
 * Usado em conjunto com `AddressMap` (mesmos `value`/`onChange`) para o ecrã
 * de criação de projetos. Geocoding remoto é feito via Google sem chamadas extra.
 */
export function AddressAutocompleteInput({
  value,
  onChange,
  placeholder,
  className,
}: {
  value: AddressMapValue
  onChange: (next: AddressMapValue) => void
  placeholder?: string
  className?: string
}) {
  const t = useTranslations('addressMapPicker')
  const apiKey = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''
  const inputRef = useRef<HTMLInputElement | null>(null)
  const acRef = useRef<google.maps.places.Autocomplete | null>(null)
  const [ready, setReady] = useState(false)
  const [loadError, setLoadError] = useState(false)
  const [retryKey, setRetryKey] = useState(0)

  useEffect(() => {
    if (!apiKey || !inputRef.current) return
    let cancelled = false
    setLoadError(false)
    setReady(false)
    loadGoogleMapsApi(apiKey, ['places'])
      .then((google) => {
        if (cancelled || !inputRef.current) return
        if (!google.maps.places) {
          setLoadError(true)
          return
        }
        try {
          const ac = new google.maps.places.Autocomplete(inputRef.current, {
            fields: ['formatted_address', 'geometry', 'name'],
          })
          acRef.current = ac
          ac.addListener('place_changed', () => {
            const place = ac.getPlace()
            const loc = place.geometry?.location
            if (!loc) return
            onChange({
              address: place.formatted_address ?? place.name ?? value.address,
              latitude: loc.lat(),
              longitude: loc.lng(),
            })
          })
          setReady(true)
        } catch {
          setLoadError(true)
        }
      })
      .catch(() => {
        if (!cancelled) setLoadError(true)
      })
    return () => {
      cancelled = true
      acRef.current = null
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [apiKey, retryKey])

  // Sync external address changes (eg. after click on map → reverse geocode)
  useEffect(() => {
    if (inputRef.current && document.activeElement !== inputRef.current) {
      inputRef.current.value = value.address
    }
  }, [value.address])

  return (
    <div className={`relative ${className ?? ''}`}>
      <MapPin className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-text-disabled pointer-events-none" />
      <input
        ref={inputRef}
        type="text"
        defaultValue={value.address}
        onChange={(e) => onChange({ ...value, address: e.target.value })}
        placeholder={placeholder ?? t('searchPlaceholder')}
        className="w-full bg-surface border border-border rounded-input pl-9 pr-9 py-2 text-text-primary text-sm focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30 transition-colors"
      />
      {!ready && apiKey && !loadError && (
        <Loader2 className="w-4 h-4 absolute right-3 top-1/2 -translate-y-1/2 text-text-disabled animate-spin" />
      )}
      {loadError && (
        <button
          type="button"
          title={t('retry')}
          onClick={() => setRetryKey((k) => k + 1)}
          className="absolute right-2 top-1/2 -translate-y-1/2 text-xs text-accent hover:underline px-1"
        >
          {t('retry')}
        </button>
      )}
    </div>
  )
}

/**
 * Mapa interativo com pin que reflete `value`. Cliques e arrastos do pin
 * disparam reverse geocoding e atualizam `value.address` automaticamente.
 */
export function AddressMap({
  value,
  onChange,
  initialCenter = DEFAULT_CENTER,
  initialZoom = DEFAULT_ZOOM,
  className,
}: {
  value: AddressMapValue
  onChange: (next: AddressMapValue) => void
  initialCenter?: { lat: number; lng: number }
  initialZoom?: number
  className?: string
}) {
  const t = useTranslations('addressMapPicker')
  const apiKey = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''

  const mapNodeRef = useRef<HTMLDivElement | null>(null)
  const mapRef = useRef<google.maps.Map | null>(null)
  const markerRef = useRef<google.maps.Marker | null>(null)
  const geocoderRef = useRef<google.maps.Geocoder | null>(null)
  const valueRef = useRef(value)
  valueRef.current = value

  const [ready, setReady] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [resolving, setResolving] = useState(false)

  useEffect(() => {
    if (!apiKey) {
      setError(t('missingApiKey'))
      return
    }
    let cancelled = false
    loadGoogleMapsApi(apiKey, ['places'])
      .then((google) => {
        if (cancelled || !mapNodeRef.current) return
        const startCenter =
          value.latitude !== undefined && value.longitude !== undefined
            ? { lat: value.latitude, lng: value.longitude }
            : initialCenter
        const startZoom =
          value.latitude !== undefined && value.longitude !== undefined ? PINNED_ZOOM : initialZoom

        const map = new google.maps.Map(mapNodeRef.current, {
          center: startCenter,
          zoom: startZoom,
          mapTypeControl: true,
          mapTypeControlOptions: { position: google.maps.ControlPosition.TOP_RIGHT },
          streetViewControl: false,
          fullscreenControl: false,
          clickableIcons: false,
        })
        mapRef.current = map
        geocoderRef.current = new google.maps.Geocoder()

        if (value.latitude !== undefined && value.longitude !== undefined) {
          placeMarker(google, map, { lat: value.latitude, lng: value.longitude })
        }

        map.addListener('click', (e: google.maps.MapMouseEvent) => {
          if (!e.latLng) return
          const pos = { lat: e.latLng.lat(), lng: e.latLng.lng() }
          placeMarker(google, map, pos)
          reverseGeocodeAndEmit(pos)
        })

        setReady(true)
      })
      .catch(() => {
        if (!cancelled) setError(t('loadError'))
      })
    return () => {
      cancelled = true
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [apiKey])

  // React to external coordinate updates (eg. user picked from autocomplete)
  useEffect(() => {
    const map = mapRef.current
    if (!map || !window.google?.maps) return
    if (value.latitude !== undefined && value.longitude !== undefined) {
      const pos = { lat: value.latitude, lng: value.longitude }
      placeMarker(window.google, map, pos)
      map.panTo(pos)
      if ((map.getZoom() ?? 0) < 13) map.setZoom(PINNED_ZOOM)
    } else if (markerRef.current) {
      markerRef.current.setMap(null)
      markerRef.current = null
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value.latitude, value.longitude])

  function placeMarker(
    google: typeof window.google,
    map: google.maps.Map,
    pos: { lat: number; lng: number },
  ) {
    if (!markerRef.current) {
      markerRef.current = new google.maps.Marker({
        map,
        position: pos,
        draggable: true,
        animation: google.maps.Animation.DROP,
      })
      markerRef.current.addListener('dragend', () => {
        const p = markerRef.current?.getPosition()
        if (!p) return
        reverseGeocodeAndEmit({ lat: p.lat(), lng: p.lng() })
      })
    } else {
      markerRef.current.setPosition(pos)
    }
  }

  function reverseGeocodeAndEmit(pos: { lat: number; lng: number }) {
    const geocoder = geocoderRef.current
    if (!geocoder) {
      onChange({
        address: `${pos.lat.toFixed(6)}, ${pos.lng.toFixed(6)}`,
        latitude: pos.lat,
        longitude: pos.lng,
      })
      return
    }
    setResolving(true)
    geocoder.geocode({ location: pos }, (results, status) => {
      setResolving(false)
      const formatted =
        status === 'OK'
          ? results?.find((r) => r.types.includes('street_address'))?.formatted_address ??
            results?.[0]?.formatted_address ??
            ''
          : ''
      onChange({
        address: formatted || `${pos.lat.toFixed(6)}, ${pos.lng.toFixed(6)}`,
        latitude: pos.lat,
        longitude: pos.lng,
      })
    })
  }

  function recenter() {
    const map = mapRef.current
    if (!map) return
    if (value.latitude !== undefined && value.longitude !== undefined) {
      map.panTo({ lat: value.latitude, lng: value.longitude })
      map.setZoom(PINNED_ZOOM)
    } else {
      map.panTo(initialCenter)
      map.setZoom(initialZoom)
    }
  }

  return (
    <div className={`relative rounded-card overflow-hidden border border-border bg-surface-hover ${className ?? ''}`}>
      <div ref={mapNodeRef} className="w-full h-full min-h-[320px]" />
      {!ready && !error && (
        <div className="absolute inset-0 flex items-center justify-center bg-surface/70 backdrop-blur-sm text-sm text-text-secondary">
          {t('loading')}
        </div>
      )}
      {error && (
        <div className="absolute inset-0 flex flex-col items-center justify-center gap-2 bg-surface/95 text-sm text-text-secondary p-6 text-center">
          <AlertCircle className="w-6 h-6 text-warning" />
          <p>{error}</p>
        </div>
      )}
      {ready && value.latitude === undefined && !error && (
        <div className="pointer-events-none absolute top-3 left-1/2 -translate-x-1/2 bg-surface/95 border border-border rounded-full px-3 py-1.5 text-xs text-text-secondary shadow-sm">
          {t('hint')}
        </div>
      )}
      {ready && (
        <button
          type="button"
          onClick={recenter}
          title={t('recenter')}
          className="absolute bottom-3 right-3 bg-surface border border-border rounded-full p-2 text-text-secondary hover:text-text-primary shadow-sm"
        >
          <Crosshair className="w-4 h-4" />
        </button>
      )}
      {resolving && (
        <div className="absolute bottom-3 left-3 bg-surface/95 border border-border rounded-full px-3 py-1.5 text-xs text-text-secondary shadow-sm">
          {t('resolving')}
        </div>
      )}
    </div>
  )
}
