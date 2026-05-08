import { PublicGalleryView, type PublicGalleryData } from '@/components/features/gallery/PublicGalleryView'

const API_BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000'

function resolvePublicMediaUrl(url: string): string {
  try {
    const parsedUrl = new URL(url)
    if (parsedUrl.hostname === 'localhost' || parsedUrl.hostname === '127.0.0.1') {
      const apiUrl = new URL(API_BASE)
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

export default async function PublicGalleryPage({
  params,
}: {
  params: Promise<{ token: string }>
}) {
  const { token } = await params
  const headers: Record<string, string> = {}
  if (/ngrok/i.test(API_BASE)) {
    headers['ngrok-skip-browser-warning'] = 'true'
  }

  try {
    const response = await fetch(`${API_BASE}/gallery/${token}`, {
      method: 'GET',
      headers,
      cache: 'no-store',
    })

    if (!response.ok) {
      return <PublicGalleryView data={null} isInvalid />
    }

    const data = (await response.json()) as PublicGalleryData
    return <PublicGalleryView data={normalizeGalleryData(data)} />
  } catch {
    return <PublicGalleryView data={null} isInvalid />
  }
}

function normalizeGalleryData(input: PublicGalleryData & Record<string, unknown>): PublicGalleryData {
  const rawPhases = (input.phases ?? input.validatedPhases ?? []) as Array<Record<string, unknown>>
  const orgFallback = (input.organization ?? {}) as Record<string, unknown>
  const projectFallback = (input.project ?? {}) as Record<string, unknown>
  const phases = rawPhases.map((phase, phaseIndex) => {
    const rawEvidences = (phase.evidences ?? phase.evidence ?? phase.photos ?? []) as Array<Record<string, unknown>>
    return {
      id: String(phase.id ?? `phase-${phaseIndex}`),
      name: String(phase.name ?? 'Fase'),
      status: typeof phase.status === 'string' ? phase.status : undefined,
      evidences: rawEvidences
        .map((ev, evidenceIndex) => ({
          id: String(ev.id ?? `evidence-${phaseIndex}-${evidenceIndex}`),
          fileUrl: resolvePublicMediaUrl(String(ev.fileUrl ?? ev.url ?? '')),
        }))
        .filter((ev) => !!ev.fileUrl),
    }
  })

  return {
    org: {
      name: typeof input.org?.name === 'string' ? input.org.name : typeof orgFallback.name === 'string' ? orgFallback.name : null,
      logoUrl:
        typeof input.org?.logoUrl === 'string'
          ? resolvePublicMediaUrl(input.org.logoUrl)
          : typeof orgFallback.logoUrl === 'string'
            ? resolvePublicMediaUrl(orgFallback.logoUrl)
            : null,
    },
    project: {
      title:
        typeof projectFallback.title === 'string'
          ? projectFallback.title
          : typeof input.projectName === 'string'
            ? input.projectName
            : null,
      completedAt:
        typeof projectFallback.completedAt === 'string'
          ? projectFallback.completedAt
          : typeof input.completedAt === 'string'
            ? input.completedAt
            : null,
    },
    phases,
  }
}
