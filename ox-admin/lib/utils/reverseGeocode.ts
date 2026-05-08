import { loadGoogleMapsApi } from './googleMaps'

/**
 * Reverse geocoding com cache em memória (chave = "lat,lng" arredondado a 5 casas).
 * Usado para mostrar endereços de evidências (lat/lng → "Rua X, 12, Lisboa").
 */

const cache = new Map<string, string>()
const inflight = new Map<string, Promise<string | null>>()

function key(lat: number, lng: number) {
  return `${lat.toFixed(5)},${lng.toFixed(5)}`
}

export async function reverseGeocode(
  lat: number,
  lng: number,
  apiKey: string,
): Promise<string | null> {
  const k = key(lat, lng)
  if (cache.has(k)) return cache.get(k) ?? null
  if (inflight.has(k)) return inflight.get(k) ?? null

  const promise = (async () => {
    try {
      const google = await loadGoogleMapsApi(apiKey)
      const geocoder = new google.maps.Geocoder()
      const result = await geocoder.geocode({ location: { lat, lng } })
      const formatted =
        result.results.find((r) => r.types.includes('street_address'))?.formatted_address ??
        result.results[0]?.formatted_address ??
        null
      if (formatted) cache.set(k, formatted)
      return formatted
    } catch {
      return null
    } finally {
      inflight.delete(k)
    }
  })()

  inflight.set(k, promise)
  return promise
}
