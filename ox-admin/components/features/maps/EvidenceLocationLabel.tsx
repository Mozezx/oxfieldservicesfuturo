'use client'

import { useEffect, useState } from 'react'
import { useTranslations } from 'next-intl'
import { MapPin, Loader2 } from 'lucide-react'
import { reverseGeocode } from '@/lib/utils/reverseGeocode'

/**
 * Mostra o endereço resolvido (reverse geocoded) a partir das coordenadas
 * GPS de uma evidência. Cai para coordenadas se não conseguir resolver.
 *
 * Exemplo:
 *   <EvidenceLocationLabel latitude={38.72} longitude={-9.13} />
 *   → "📍 R. Augusta 100, 1100-053 Lisboa"
 */
interface EvidenceLocationLabelProps {
  latitude?: number | null
  longitude?: number | null
  /** Estilo compacto (uma linha, sem ícone) */
  compact?: boolean
  className?: string
}

export function EvidenceLocationLabel({
  latitude,
  longitude,
  compact = false,
  className,
}: EvidenceLocationLabelProps) {
  const t = useTranslations('evidenceLocation')
  const apiKey = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''
  const [address, setAddress] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (latitude == null || longitude == null) return
    if (!apiKey) return
    let cancelled = false
    setLoading(true)
    reverseGeocode(latitude, longitude, apiKey)
      .then((result) => {
        if (!cancelled) setAddress(result)
      })
      .finally(() => {
        if (!cancelled) setLoading(false)
      })
    return () => {
      cancelled = true
    }
  }, [latitude, longitude, apiKey])

  if (latitude == null || longitude == null) return null

  const fallback = `${latitude.toFixed(5)}, ${longitude.toFixed(5)}`
  const label = address ?? fallback

  const mapsUrl = `https://www.google.com/maps?q=${latitude},${longitude}`

  if (compact) {
    return (
      <a
        href={mapsUrl}
        target="_blank"
        rel="noreferrer"
        title={address ? `${label} (${fallback})` : t('openInMaps')}
        className={`inline-flex items-center gap-1 text-xs text-text-secondary hover:text-accent transition-colors ${className ?? ''}`}
      >
        {loading ? (
          <Loader2 className="w-3 h-3 animate-spin shrink-0" />
        ) : (
          <MapPin className="w-3 h-3 shrink-0" />
        )}
        <span className="truncate">{label}</span>
      </a>
    )
  }

  return (
    <a
      href={mapsUrl}
      target="_blank"
      rel="noreferrer"
      title={address ? fallback : t('openInMaps')}
      className={`inline-flex items-start gap-1.5 text-xs text-text-secondary hover:text-accent transition-colors ${className ?? ''}`}
    >
      {loading ? (
        <Loader2 className="w-3.5 h-3.5 animate-spin shrink-0 mt-0.5" />
      ) : (
        <MapPin className="w-3.5 h-3.5 shrink-0 mt-0.5" />
      )}
      <span className="leading-snug min-w-0">{label}</span>
    </a>
  )
}
