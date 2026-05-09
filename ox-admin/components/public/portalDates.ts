/**
 * Datas do portal público: sempre o mesmo fuso + locale para o HTML do SSR coincidir com o cliente.
 * Evita hydration mismatch (React #418 / #425) e agrupamento por dia inconsistente.
 */
export const PORTAL_LOCALE = 'pt-PT'
export const PORTAL_TIMEZONE = 'Europe/Lisbon'

function safeDate(iso: string): Date | null {
  const d = new Date(iso)
  return Number.isNaN(d.getTime()) ? null : d
}

/** Chave YYYY-MM-DD no calendário de PORTAL_TIMEZONE (agrupar fotos por dia). */
export function portalDayKey(iso: string): string {
  const d = safeDate(iso)
  if (!d) return iso.slice(0, 10)
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: PORTAL_TIMEZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(d)
}

function calendarYearInPortalTz(d: Date): number {
  return parseInt(
    new Intl.DateTimeFormat('en', { timeZone: PORTAL_TIMEZONE, year: 'numeric' }).format(d),
    10,
  )
}

/** Cabeçalho de grupo (dia por extenso). */
export function portalDayHeading(iso: string): string {
  const d = safeDate(iso)
  if (!d) return iso.slice(0, 10)
  const now = new Date()
  const sameYear = calendarYearInPortalTz(d) === calendarYearInPortalTz(now)
  return new Intl.DateTimeFormat(PORTAL_LOCALE, {
    timeZone: PORTAL_TIMEZONE,
    day: 'numeric',
    month: 'long',
    ...(sameYear ? {} : { year: 'numeric' }),
  }).format(d)
}

/** Legenda curta na lightbox. */
export function portalPhotoCaptionDate(iso: string): string {
  const d = safeDate(iso)
  if (!d) return ''
  const now = new Date()
  const sameYear = calendarYearInPortalTz(d) === calendarYearInPortalTz(now)
  return new Intl.DateTimeFormat(PORTAL_LOCALE, {
    timeZone: PORTAL_TIMEZONE,
    day: 'numeric',
    month: 'short',
    ...(sameYear ? {} : { year: 'numeric' }),
  }).format(d)
}

/** Data de criação do projeto (linha por baixo do título). */
export function portalProjectCreatedLabel(iso: string | null | undefined): string | null {
  if (iso == null || iso === '') return null
  const d = safeDate(iso)
  if (!d) return null
  return new Intl.DateTimeFormat(PORTAL_LOCALE, {
    timeZone: PORTAL_TIMEZONE,
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(d)
}

/** Data de vencimento em listas (invoices). */
export function portalShortDate(iso: string): string {
  const d = safeDate(iso)
  if (!d) return ''
  return new Intl.DateTimeFormat(PORTAL_LOCALE, {
    timeZone: PORTAL_TIMEZONE,
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(d)
}
