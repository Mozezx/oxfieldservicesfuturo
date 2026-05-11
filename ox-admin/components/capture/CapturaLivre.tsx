'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Loader2, X } from 'lucide-react'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { cn } from '@/lib/utils/cn'
import {
  useCaptureRecent,
  useProcessCapture,
  useDeleteCaptureItem,
  captureErrorMessage,
  type CaptureCategory,
} from '@/lib/queries/useCapture'

const CATEGORY_BADGE: Record<CaptureCategory, string> = {
  Ideia: 'bg-blue-500/15 text-blue-600 dark:text-blue-400',
  Oportunidade: 'bg-amber-500/15 text-amber-700 dark:text-amber-400',
  Sistema: 'bg-violet-500/15 text-violet-700 dark:text-violet-300',
  Tarefa: 'bg-green-500/15 text-green-700 dark:text-green-400',
  Futuro: 'bg-sky-500/15 text-sky-700 dark:text-sky-400',
  Preocupação: 'bg-red-400/15 text-red-600 dark:text-red-400',
}

function isCaptureCategory(c: string): c is CaptureCategory {
  return c in CATEGORY_BADGE
}

export function CapturaLivre() {
  const t = useTranslations('capture')
  const [text, setText] = useState('')
  const { data: recent = [], isLoading: recentLoading } = useCaptureRecent()
  const processMut = useProcessCapture()
  const deleteMut = useDeleteCaptureItem()

  async function onProcess() {
    const trimmed = text.trim()
    if (!trimmed) {
      toast.error(t('emptyError'))
      return
    }
    try {
      await processMut.mutateAsync(trimmed)
      toast.success(t('processedToast'))
    } catch (e) {
      toast.error(captureErrorMessage(e, t('processError')))
    }
  }

  function onClear() {
    setText('')
  }

  async function onDelete(id: string) {
    try {
      await deleteMut.mutateAsync(id)
      toast.success(t('deletedToast'))
    } catch (e) {
      toast.error(captureErrorMessage(e, t('deleteError')))
    }
  }

  return (
    <Card className="space-y-4">
      <div>
        <h2 className="text-sm font-semibold uppercase tracking-wide text-text-primary">
          {t('title')}
        </h2>
        <p className="text-sm text-text-secondary mt-1">{t('subtitle')}</p>
        <p className="text-xs text-text-secondary/80 mt-0.5">{t('hintMax')}</p>
      </div>

      <textarea
        value={text}
        onChange={(e) => setText(e.target.value)}
        maxLength={3000}
        rows={6}
        placeholder={t('placeholder')}
        className={cn(
          'w-full resize-y min-h-[140px] max-h-[320px] rounded-lg border border-border bg-surface',
          'px-3 py-2.5 text-sm text-text-primary placeholder:text-text-secondary/60',
          'focus:outline-none focus:ring-2 focus:ring-accent/30 focus:border-accent',
        )}
        disabled={processMut.isPending}
        aria-label={t('ariaTextarea')}
      />

      <div className="flex flex-wrap gap-2">
        <Button
          variant="primary"
          size="md"
          onClick={onProcess}
          disabled={processMut.isPending}
        >
          {processMut.isPending ? (
            <Loader2 className="h-4 w-4 animate-spin" aria-hidden />
          ) : null}
          {t('process')}
        </Button>
        <Button variant="secondary" size="md" onClick={onClear} disabled={processMut.isPending}>
          {t('clear')}
        </Button>
      </div>

      <div className="border-t border-border pt-4 space-y-3">
        <h3 className="text-xs font-semibold uppercase tracking-wide text-text-secondary">
          {t('recentTitle')}
        </h3>
        {recentLoading ? (
          <p className="text-sm text-text-secondary">{t('loading')}</p>
        ) : recent.length === 0 ? (
          <p className="text-sm text-text-secondary">{t('emptyRecent')}</p>
        ) : (
          <ul className="space-y-2">
            {recent.map((item) => {
              const badgeClass = isCaptureCategory(item.category)
                ? CATEGORY_BADGE[item.category]
                : 'bg-surface-hover text-text-secondary'
              const shortLabel = isCaptureCategory(item.category)
                ? t(`catShort.${item.category}`)
                : item.category
              return (
                <li
                  key={item.id}
                  className="flex items-start gap-2 rounded-lg border border-border/60 bg-surface-hover/40 px-3 py-2"
                >
                  <span className="flex-1 min-w-0 text-sm text-text-primary">{item.content}</span>
                  <span
                    className={cn(
                      'shrink-0 rounded-full px-2 py-0.5 text-xs font-medium',
                      badgeClass,
                    )}
                  >
                    {shortLabel}
                  </span>
                  <button
                    type="button"
                    onClick={() => onDelete(item.id)}
                    disabled={deleteMut.isPending}
                    className="shrink-0 rounded p-1 text-text-secondary hover:bg-error-muted/40 hover:text-error"
                    aria-label={t('deleteAria')}
                  >
                    <X className="h-4 w-4" />
                  </button>
                </li>
              )
            })}
          </ul>
        )}
      </div>
    </Card>
  )
}
