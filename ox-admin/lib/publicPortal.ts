import { cache } from 'react'
import type { PublicProjectView } from '@/components/public/types'

const API_BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'

/** Origem do site Next (admin + portal /p, /pay). Não confundir com NEXT_PUBLIC_API_URL. */
export function getPublicSiteOrigin(): string {
  const fromEnv = process.env.NEXT_PUBLIC_SITE_URL?.trim()
  if (fromEnv) return fromEnv.replace(/\/$/, '')
  if (typeof window !== 'undefined') return window.location.origin
  return ''
}

export function publicApiHeaders(): Record<string, string> {
  const headers: Record<string, string> = {}
  if (/ngrok/i.test(API_BASE)) {
    headers['ngrok-skip-browser-warning'] = 'true'
  }
  return headers
}

function resolvePublicMediaUrl(url: string): string {
  try {
    const parsedUrl = new URL(url)
    if (parsedUrl.hostname === 'localhost' || parsedUrl.hostname === '127.0.0.1') {
      const apiUrl = new URL(API_BASE)
      // Keep the media service port when API and storage run on different ports locally.
      const targetPort = parsedUrl.port || apiUrl.port
      parsedUrl.protocol = apiUrl.protocol
      parsedUrl.hostname = apiUrl.hostname
      parsedUrl.port = targetPort
      return parsedUrl.toString()
    }
  } catch {
    // Keep original URL when parsing fails.
  }
  return url
}

function normalizePublicProjectView(data: PublicProjectView): PublicProjectView {
  return {
    ...data,
    organizationLogo: data.organizationLogo
      ? resolvePublicMediaUrl(data.organizationLogo)
      : data.organizationLogo,
    phases: data.phases.map((phase) => ({
      ...phase,
      evidences: phase.evidences.map((evidence) => ({
        ...evidence,
        url: resolvePublicMediaUrl(evidence.url),
      })),
    })),
    directEvidences: (data.directEvidences ?? []).map((evidence) => ({
      ...evidence,
      url: resolvePublicMediaUrl(evidence.url),
    })),
  }
}

async function fetchPublicProjectViewUncached(token: string): Promise<PublicProjectView | null> {
  try {
    const res = await fetch(
      `${API_BASE}/projects/public/${encodeURIComponent(token)}`,
      {
        headers: publicApiHeaders(),
        cache: 'no-store',
      },
    )
    if (!res.ok) return null
    const payload = (await res.json()) as PublicProjectView
    return normalizePublicProjectView(payload)
  } catch {
    return null
  }
}

/** Dedupes between `generateMetadata` and the page for the same request. */
export const fetchPublicProjectView = cache(fetchPublicProjectViewUncached)

export function isLikelyMobileUserAgent(ua: string | null): boolean {
  if (!ua) return false
  return /Mobile|Android|iPhone|iPod|webOS|BlackBerry|IEMobile|Opera Mini/i.test(ua)
}
