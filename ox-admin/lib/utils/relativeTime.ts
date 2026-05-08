/** Relative time for admin UI (pt-BR style "há X min" when locale is pt). */
export function formatRelativeTime(iso: string, locale: string): string {
  const d = new Date(iso)
  const diffMs = Date.now() - d.getTime()
  const diffMins = Math.floor(diffMs / 60_000)
  if (diffMins < 1) {
    return locale === 'en' ? 'just now' : 'agora'
  }
  if (diffMins < 60) {
    if (locale === 'en') return `${diffMins} min ago`
    return `há ${diffMins} min`
  }
  const diffH = Math.floor(diffMins / 60)
  if (diffH < 24) {
    if (locale === 'en') return `${diffH}h ago`
    return `há ${diffH}h`
  }
  const diffD = Math.floor(diffH / 24)
  if (diffD < 7) {
    if (locale === 'en') return `${diffD}d ago`
    return `há ${diffD}d`
  }
  try {
    const tag =
      locale === 'pt'
        ? 'pt-BR'
        : locale === 'nl'
          ? 'nl-NL'
          : locale === 'es'
            ? 'es-ES'
            : 'en-US'
    return d.toLocaleDateString(tag, { day: 'numeric', month: 'short' })
  } catch {
    return iso
  }
}
