'use client'

import { useMemo, useState } from 'react'
import { useTranslations, useLocale } from 'next-intl'
import toast from 'react-hot-toast'
import { QRCodeSVG } from 'qrcode.react'
import {
  Copy,
  Mail,
  MessageCircle,
  QrCode,
  RefreshCw,
  Eye,
  Link2,
} from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { cn } from '@/lib/utils/cn'
import {
  useProjectPublicToken,
  useRegenerateProjectPublicToken,
} from '@/lib/queries/useProjects'
import { getPublicSiteOrigin } from '@/lib/publicPortal'
import { formatDistanceToNow } from 'date-fns/formatDistanceToNow'
import { enUS, ptBR, es as esLocale, nl as nlLocale } from 'date-fns/locale'

const DF_LOCALES = {
  en: enUS,
  pt: ptBR,
  es: esLocale,
  nl: nlLocale,
} as const

function portalRelativeTime(iso: string, locale: string): string {
  const loc =
    DF_LOCALES[locale as keyof typeof DF_LOCALES] ?? enUS
  return formatDistanceToNow(new Date(iso), { addSuffix: true, locale: loc })
}

function clientFirstName(full?: string | null): string {
  const s = full?.trim()
  if (!s) return ''
  return s.split(/\s+/)[0] ?? ''
}

export interface ClientShareSectionProps {
  projectId: string
  /** From API when CLIENT_PORTAL_URL / APP_PUBLIC_URL is set */
  publicUrl?: string | null
  projectTitle: string
  clientName?: string | null
  organizationName?: string | null
  /** Optional portal visitor identification timestamp */
  publicPortalIdentifiedAt?: string | null
  /** Less padding / no top summary when nested in another modal */
  embedded?: boolean
}

export function ClientShareSection({
  projectId,
  publicUrl,
  projectTitle,
  clientName,
  organizationName,
  publicPortalIdentifiedAt,
  embedded,
}: ClientShareSectionProps) {
  const t = useTranslations('projectDetail.clientShare')
  const locale = useLocale()
  const [qrOpen, setQrOpen] = useState(false)

  const { data: tokenRow, isLoading: tokenLoading } = useProjectPublicToken(projectId)
  const regenerateMut = useRegenerateProjectPublicToken(projectId)

  const resolvedUrl = useMemo(() => {
    if (publicUrl) return publicUrl
    if (typeof window === 'undefined' || !tokenRow?.token) return null
    return `${getPublicSiteOrigin()}/p/${encodeURIComponent(tokenRow.token)}`
  }, [publicUrl, tokenRow?.token])

  const shareBody = useMemo(() => {
    const first = clientFirstName(clientName)
    return t('shareBody', {
      clientFirstName: first || t('clientFallback'),
      title: projectTitle,
      url: resolvedUrl ?? '',
      orgLine: organizationName?.trim()
        ? t('teamLine', { organization: organizationName.trim() })
        : t('teamFallback'),
    })
  }, [t, clientName, projectTitle, resolvedUrl, organizationName])

  const mailtoHref = useMemo(() => {
    const subject = t('emailSubject', { title: projectTitle })
    return `mailto:?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(shareBody)}`
  }, [t, projectTitle, shareBody])

  const whatsappHref = useMemo(() => {
    return `https://wa.me/?text=${encodeURIComponent(shareBody)}`
  }, [shareBody])

  async function copyLink() {
    if (!resolvedUrl) {
      toast.error(t('copyError'))
      return
    }
    try {
      await navigator.clipboard.writeText(resolvedUrl)
      toast.success(t('copied'))
    } catch {
      toast.error(t('copyError'))
    }
  }

  async function rotateLink() {
    if (!window.confirm(t('rotateConfirm'))) return
    try {
      await regenerateMut.mutateAsync()
      toast.success(t('rotateSuccess'))
    } catch {
      toast.error(t('rotateError'))
    }
  }

  const lastSeenLabel =
    publicPortalIdentifiedAt &&
    portalRelativeTime(publicPortalIdentifiedAt, locale)

  return (
    <>
      <div
        className={
          embedded
            ? 'space-y-4'
            : 'rounded-card border border-border bg-surface p-4 sm:p-5 space-y-4'
        }
      >
        <div className="flex items-start gap-3">
          <div className="rounded-lg bg-accent/10 p-2 text-accent shrink-0">
            <Link2 className="h-5 w-5" />
          </div>
          <div className="min-w-0 flex-1">
            <h3 className="text-base font-semibold text-text-primary">{t('title')}</h3>
            <p className="text-sm text-text-secondary mt-0.5">{t('description')}</p>
          </div>
        </div>

        <div className="flex flex-col sm:flex-row gap-2">
          <input
            readOnly
            value={
              tokenLoading && !publicUrl
                ? t('loadingUrl')
                : resolvedUrl ?? ''
            }
            placeholder={t('urlPlaceholder')}
            className="flex-1 rounded-btn border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary font-mono truncate"
          />
          <Button
            variant="secondary"
            size="sm"
            className="shrink-0"
            onClick={() => void copyLink()}
            disabled={!resolvedUrl}
          >
            <Copy className="h-4 w-4" />
            {t('copy')}
          </Button>
        </div>

        {!resolvedUrl && !tokenLoading && (
          <p className="text-xs text-warning">{t('urlUnavailable')}</p>
        )}

        <div className="flex flex-wrap gap-2">
          <a
            href={resolvedUrl ? whatsappHref : undefined}
            aria-disabled={!resolvedUrl}
            onClick={(e) => {
              if (!resolvedUrl) e.preventDefault()
            }}
            target="_blank"
            rel="noopener noreferrer"
            className={cn(
              'inline-flex items-center justify-center gap-2 rounded-btn px-3 py-1.5 text-sm transition-colors',
              'border border-border text-text-primary bg-surface hover:bg-surface-hover',
              'focus:outline-none focus:ring-2 focus:ring-accent/50',
              !resolvedUrl && 'pointer-events-none opacity-50',
            )}
          >
            <MessageCircle className="h-4 w-4" />
            {t('whatsapp')}
          </a>
          <a
            href={resolvedUrl ? mailtoHref : undefined}
            aria-disabled={!resolvedUrl}
            onClick={(e) => {
              if (!resolvedUrl) e.preventDefault()
            }}
            className={cn(
              'inline-flex items-center justify-center gap-2 rounded-btn px-3 py-1.5 text-sm transition-colors',
              'border border-border text-text-primary bg-surface hover:bg-surface-hover',
              'focus:outline-none focus:ring-2 focus:ring-accent/50',
              !resolvedUrl && 'pointer-events-none opacity-50',
            )}
          >
            <Mail className="h-4 w-4" />
            {t('email')}
          </a>
          <Button
            variant="secondary"
            size="sm"
            onClick={() => setQrOpen(true)}
            disabled={!resolvedUrl}
          >
            <QrCode className="h-4 w-4" />
            {t('qr')}
          </Button>
          <Button
            variant="ghost"
            size="sm"
            className="text-text-secondary"
            onClick={() => void rotateLink()}
            disabled={regenerateMut.isPending}
          >
            <RefreshCw
              className={`h-4 w-4 ${regenerateMut.isPending ? 'animate-spin' : ''}`}
            />
            {regenerateMut.isPending ? t('rotating') : t('rotate')}
          </Button>
        </div>

        {publicPortalIdentifiedAt ? (
          <p className="inline-flex items-center gap-1.5 text-xs text-text-secondary border-t border-border pt-3">
            <Eye className="h-3.5 w-3.5 shrink-0" />
            {t('lastIdentify', { time: lastSeenLabel })}
          </p>
        ) : (
          <p className="text-xs text-text-muted border-t border-border pt-3">{t('lastNever')}</p>
        )}
      </div>

      <Modal isOpen={qrOpen} onClose={() => setQrOpen(false)} title={t('qrTitle')}>
        {resolvedUrl && (
          <div className="flex flex-col items-center gap-4">
            <QRCodeSVG value={resolvedUrl} size={220} level="M" includeMargin />
            <p className="text-xs text-text-secondary text-center break-all">{resolvedUrl}</p>
            <Button variant="secondary" size="sm" onClick={() => void copyLink()}>
              <Copy className="h-4 w-4" />
              {t('copy')}
            </Button>
          </div>
        )}
      </Modal>
    </>
  )
}
