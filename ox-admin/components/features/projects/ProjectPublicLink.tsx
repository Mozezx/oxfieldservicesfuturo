'use client'

import { useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Copy, Eye, Link as LinkIcon, Link2Off, ChevronDown } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import {
  type GalleryLink,
  useCreateGalleryLink,
  useProjectGalleryLinks,
  useRevokeGalleryLink,
} from '@/lib/queries/useGalleryLinks'
import { formatDate } from '@/lib/utils/formatDate'

export function ProjectPublicLink({ projectId }: { projectId: string }) {
  const t = useTranslations('projectDetail.publicLink')
  const { data: links = [], isLoading } = useProjectGalleryLinks(projectId)
  const createMut = useCreateGalleryLink(projectId)
  const revokeMut = useRevokeGalleryLink(projectId)
  const [hasExpiration, setHasExpiration] = useState(false)
  const [expiresAt, setExpiresAt] = useState('')

  const activeLink = useMemo(() => {
    return links.find((item) => item.status === 'active' && !item.revokedAt) ?? null
  }, [links])

  async function copyToClipboard(value: string) {
    try {
      await navigator.clipboard.writeText(value)
      toast.success(t('copied'))
    } catch {
      toast.error(t('copyError'))
    }
  }

  async function handleCreate() {
    try {
      const payloadDate = hasExpiration && expiresAt ? new Date(expiresAt).toISOString() : null
      const created = await createMut.mutateAsync(payloadDate)
      if (created?.url) {
        await copyToClipboard(created.url)
      }
      toast.success(t('created'))
    } catch {
      toast.error(t('createError'))
    }
  }

  async function handleRevoke(link: GalleryLink) {
    if (!window.confirm(t('revokeConfirm'))) return
    try {
      await revokeMut.mutateAsync(link.id)
      toast.success(t('revoked'))
    } catch {
      toast.error(t('revokeError'))
    }
  }

  return (
    <details className="rounded-card border border-border bg-surface p-4" open>
      <summary className="flex cursor-pointer list-none items-center justify-between">
        <span className="text-base font-semibold text-text-primary">{t('title')}</span>
        <ChevronDown className="h-4 w-4 text-text-secondary" />
      </summary>

      <div className="mt-4 space-y-4">
        {isLoading ? (
          <p className="text-sm text-text-secondary">{t('loading')}</p>
        ) : !activeLink ? (
          <div className="rounded-lg border border-border p-4">
            <div className="mb-3 flex items-center gap-2 text-text-secondary">
              <Link2Off className="h-4 w-4" />
              <p className="text-sm">{t('empty')}</p>
            </div>
            <div className="space-y-3">
              <label className="flex items-center gap-2 text-sm text-text-primary">
                <input
                  type="checkbox"
                  checked={hasExpiration}
                  onChange={(e) => setHasExpiration(e.target.checked)}
                />
                {t('setExpiration')}
              </label>
              {hasExpiration && (
                <input
                  type="datetime-local"
                  value={expiresAt}
                  onChange={(e) => setExpiresAt(e.target.value)}
                  className="w-full rounded-btn border border-border bg-surface px-3 py-2 text-sm text-text-primary"
                />
              )}
              <Button
                variant="primary"
                size="sm"
                onClick={handleCreate}
                isLoading={createMut.isPending}
              >
                {t('generate')}
              </Button>
            </div>
          </div>
        ) : (
          <div className="rounded-lg border border-border p-4 space-y-3">
            <div className="flex gap-2">
              <input
                readOnly
                value={activeLink.url}
                className="flex-1 rounded-btn border border-border bg-surface px-3 py-2 text-sm text-text-primary"
              />
              <Button variant="secondary" size="sm" onClick={() => void copyToClipboard(activeLink.url)}>
                <Copy className="h-4 w-4" />
                {t('copy')}
              </Button>
            </div>

            <div className="flex flex-wrap items-center justify-between gap-2 text-xs text-text-secondary">
              <span>{t('createdAt', { date: formatDate(activeLink.createdAt) })}</span>
              <span className="inline-flex items-center gap-1 rounded-full bg-surface-hover px-2 py-1">
                <Eye className="h-3.5 w-3.5" />
                {t('views', { count: activeLink.views ?? 0 })}
              </span>
            </div>

            <div className="flex flex-wrap items-center gap-2">
              <Button
                variant="secondary"
                size="sm"
                onClick={handleCreate}
                isLoading={createMut.isPending}
              >
                <LinkIcon className="h-4 w-4" />
                {t('generateNew')}
              </Button>
              <Button
                variant="ghost"
                size="sm"
                className="text-error hover:text-error"
                onClick={() => void handleRevoke(activeLink)}
                isLoading={revokeMut.isPending}
              >
                {t('revoke')}
              </Button>
            </div>
          </div>
        )}
      </div>
    </details>
  )
}
