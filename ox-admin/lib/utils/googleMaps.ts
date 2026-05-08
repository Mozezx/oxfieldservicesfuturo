/**
 * Carregamento partilhado do Google Maps JS SDK.
 *
 * Usado por:
 *  - app/[locale]/(dashboard)/map/MapPageClient.tsx (markers de workers)
 *  - components/features/maps/AddressMapPicker.tsx  (criação de projetos)
 *  - lib/utils/reverseGeocode.ts                    (evidências → endereço)
 *
 * Carrega o script uma única vez. Se já estiver carregado mas faltarem
 * libraries (ex.: `places`), reutiliza o mesmo elemento sem voltar a injetar.
 */

declare global {
  interface Window {
    google?: typeof google
  }
}

const SCRIPT_ID = 'google-maps-js'

let pendingPromise: Promise<typeof google> | null = null
const requestedLibraries = new Set<string>()

export type GoogleMapsLibrary = 'places' | 'marker' | 'geometry' | 'drawing'

export function loadGoogleMapsApi(
  apiKey: string,
  libraries: GoogleMapsLibrary[] = [],
): Promise<typeof google> {
  if (typeof window === 'undefined') {
    return Promise.reject(new Error('google_maps_window_unavailable'))
  }
  if (!apiKey) {
    return Promise.reject(new Error('google_maps_missing_api_key'))
  }

  libraries.forEach((lib) => requestedLibraries.add(lib))

  if (window.google?.maps && libraries.every((lib) => libraryReady(lib))) {
    return Promise.resolve(window.google)
  }

  if (pendingPromise) {
    return pendingPromise
  }

  pendingPromise = new Promise<typeof google>((resolve, reject) => {
    const existing = document.getElementById(SCRIPT_ID) as HTMLScriptElement | null
    const handleResolve = () => {
      if (window.google?.maps) resolve(window.google)
      else reject(new Error('google_maps_load_failed'))
    }
    if (existing) {
      if (window.google?.maps) {
        handleResolve()
        return
      }
      existing.addEventListener('load', handleResolve)
      existing.addEventListener('error', () => reject(new Error('google_maps_load_failed')))
      return
    }
    const script = document.createElement('script')
    script.id = SCRIPT_ID
    script.async = true
    script.defer = true
    const params = new URLSearchParams({ key: apiKey })
    const libs = Array.from(requestedLibraries)
    if (libs.length > 0) params.set('libraries', libs.join(','))
    script.src = `https://maps.googleapis.com/maps/api/js?${params.toString()}`
    script.onload = handleResolve
    script.onerror = () => reject(new Error('google_maps_load_failed'))
    document.head.appendChild(script)
  })

  return pendingPromise
}

function libraryReady(lib: GoogleMapsLibrary): boolean {
  if (!window.google?.maps) return false
  switch (lib) {
    case 'places':
      return !!window.google.maps.places
    case 'geometry':
      return !!window.google.maps.geometry
    case 'drawing':
      return !!window.google.maps.drawing
    case 'marker':
      return !!window.google.maps.marker
    default:
      return true
  }
}
