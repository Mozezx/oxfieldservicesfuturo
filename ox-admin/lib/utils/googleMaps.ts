/**
 * Carregamento partilhado do Google Maps JS SDK.
 *
 * Usado por:
 *  - app/[locale]/(dashboard)/map/MapPageClient.tsx (markers de workers)
 *  - components/features/maps/AddressMapPicker.tsx  (criação de projetos)
 *  - lib/utils/reverseGeocode.ts                    (evidências → endereço)
 *
 * As bibliotecas (ex.: `places`) têm de constar no URL do script na primeira
 * carga — não podem ser acrescentadas depois. Este módulo acumula todos os
 * pedidos e recarrega o script quando falta alguma biblioteca.
 */

declare global {
  interface Window {
    google?: typeof google
  }
}

const SCRIPT_ID = 'google-maps-js'
const LIBRARY_WAIT_MS = 12_000

let pendingPromise: Promise<typeof google> | null = null
/** Libraries baked into the script tag currently loading or last loaded. */
let pendingLibsKey: string | null = null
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

  const libsKey = sortedLibsKey()

  if (window.google?.maps && allRequestedLibrariesReady()) {
    return Promise.resolve(window.google)
  }

  const existingScript = document.getElementById(SCRIPT_ID)
  if (existingScript && window.google?.maps && !allRequestedLibrariesReady()) {
    tearDownGoogleMapsScript()
  }

  if (pendingPromise && pendingLibsKey === libsKey) {
    return pendingPromise
  }

  if (pendingPromise && pendingLibsKey !== libsKey) {
    tearDownGoogleMapsScript()
  }

  pendingLibsKey = libsKey
  pendingPromise = injectScriptAndWait(apiKey, libsKey).catch((err) => {
    pendingPromise = null
    pendingLibsKey = null
    throw err
  })

  return pendingPromise
}

function sortedLibsKey(): string {
  return Array.from(requestedLibraries).sort().join(',')
}

function allRequestedLibrariesReady(): boolean {
  return Array.from(requestedLibraries).every((lib) =>
    libraryReady(lib as GoogleMapsLibrary),
  )
}

function tearDownGoogleMapsScript(): void {
  document.getElementById(SCRIPT_ID)?.remove()
  pendingPromise = null
  pendingLibsKey = null
  try {
    delete (window as { google?: typeof google }).google
  } catch {
    // ignore — script tag already removed
  }
}

function injectScriptAndWait(apiKey: string, libsKey: string): Promise<typeof google> {
  return new Promise<typeof google>((resolve, reject) => {
    const finish = () => {
      waitForRequestedLibraries()
        .then(() => {
          if (window.google?.maps) resolve(window.google)
          else reject(new Error('google_maps_load_failed'))
        })
        .catch(reject)
    }

    const existing = document.getElementById(SCRIPT_ID) as HTMLScriptElement | null
    if (existing) {
      if (window.google?.maps) {
        finish()
        return
      }
      existing.addEventListener('load', finish, { once: true })
      existing.addEventListener(
        'error',
        () => reject(new Error('google_maps_load_failed')),
        { once: true },
      )
      return
    }

    const script = document.createElement('script')
    script.id = SCRIPT_ID
    script.async = true
    script.defer = true
    const params = new URLSearchParams({ key: apiKey })
    const libs = Array.from(requestedLibraries).sort()
    if (libs.length > 0) params.set('libraries', libs.join(','))
    script.src = `https://maps.googleapis.com/maps/api/js?${params.toString()}`
    script.onload = finish
    script.onerror = () => reject(new Error('google_maps_load_failed'))
    document.head.appendChild(script)
  })
}

function waitForRequestedLibraries(): Promise<void> {
  const libs = Array.from(requestedLibraries) as GoogleMapsLibrary[]
  if (libs.length === 0) return Promise.resolve()

  return new Promise((resolve, reject) => {
    const started = Date.now()
    const tick = () => {
      if (libs.every((lib) => libraryReady(lib))) {
        resolve()
        return
      }
      if (Date.now() - started > LIBRARY_WAIT_MS) {
        reject(new Error('google_maps_library_timeout'))
        return
      }
      requestAnimationFrame(tick)
    }
    tick()
  })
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
