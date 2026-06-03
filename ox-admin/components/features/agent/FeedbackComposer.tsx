'use client'

import { useEffect, useMemo, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import { AnimatePresence, motion } from 'framer-motion'
import { useTranslations } from 'next-intl'
import { Check, Loader2, MessageSquarePlus, Sparkles, X, AlertCircle, ExternalLink } from 'lucide-react'
import { Link } from '@/i18n/navigation'
import { Button } from '@/components/ui/Button'
import { useCreateFeedback } from '@/lib/queries/useFeedback'
import { screenFileForPath } from '@/lib/feedback/screen-registry'
import type { FeedbackDraft } from './FeedbackPicker'

interface FeedbackComposerProps {
  draft: FeedbackDraft | null
  onClose: () => void
}

/**
 * Composer do feedback: mostra o print capturado + desenho e recolhe a nota e o
 * tema (sugerido por IA quando vazio). Submete ao repositório /feedback — NÃO ao chat.
 */
export function FeedbackComposer({ draft, onClose }: FeedbackComposerProps) {
  const t = useTranslations('feedback')
  const [note, setNote] = useState('')
  const [theme, setTheme] = useState('')
  const [done, setDone] = useState(false)
  const create = useCreateFeedback()
  const textareaRef = useRef<HTMLTextAreaElement>(null)

  const previewUrl = useMemo(
    () => (draft?.screenshot ? URL.createObjectURL(draft.screenshot) : null),
    [draft?.screenshot],
  )

  useEffect(() => {
    if (draft) {
      setNote('')
      setTheme('')
      setDone(false)
      create.reset()
      setTimeout(() => textareaRef.current?.focus(), 120)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [draft])

  useEffect(() => {
    return () => {
      if (previewUrl) URL.revokeObjectURL(previewUrl)
    }
  }, [previewUrl])

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !create.isPending) onClose()
    }
    if (draft) window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [draft, create.isPending, onClose])

  if (typeof document === 'undefined') return null

  function submit() {
    if (!draft || !note.trim() || create.isPending) return
    // Caminho do ficheiro da página (App Router) → o feedback aponta direto ao
    // sítio no repositório. Quando mapeado, ocupa `elementSelector` (em vez do
    // seletor CSS); o `elementLabel` continua a descrever o elemento apontado.
    const screenFile = screenFileForPath(draft.pageUrl)
    create.mutate(
      {
        note: note.trim(),
        theme: theme.trim() || undefined,
        pageUrl: draft.pageUrl,
        elementSelector: screenFile ?? draft.target?.selector,
        elementLabel: draft.target?.label,
        screenshot: draft.screenshot ?? null,
        annotation: draft.annotation ?? null,
      },
      { onSuccess: () => setDone(true) },
    )
  }

  return createPortal(
    <AnimatePresence>
      {draft && (
        <motion.div
          data-ox-feedback-ui
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          className="fixed inset-0 z-[220] grid place-items-center p-4"
        >
          <div
            className="absolute inset-0 bg-black/40 backdrop-blur-sm"
            onClick={() => !create.isPending && onClose()}
          />
          <motion.div
            initial={{ opacity: 0, scale: 0.96, y: 12 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.96, y: 12 }}
            transition={{ type: 'spring', stiffness: 320, damping: 30 }}
            className="relative flex max-h-[88vh] w-full max-w-md flex-col overflow-hidden rounded-card border border-border bg-content-bg shadow-2xl"
          >
            {/* Cabeçalho */}
            <header className="relative overflow-hidden border-b border-border px-5 py-4">
              <div className="pointer-events-none absolute -right-8 -top-12 h-32 w-32 rounded-full bg-accent/20 blur-3xl" />
              <div className="relative flex items-center justify-between">
                <div className="flex items-center gap-2.5">
                  <div className="grid h-8 w-8 place-items-center rounded-btn bg-accent/15 text-accent ring-1 ring-accent/20">
                    <MessageSquarePlus className="h-4 w-4" />
                  </div>
                  <h2 className="text-sm font-semibold text-text-primary">{t('composerTitle')}</h2>
                </div>
                <button
                  type="button"
                  onClick={() => !create.isPending && onClose()}
                  aria-label={t('close')}
                  className="grid h-8 w-8 place-items-center rounded-btn text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
            </header>

            {done ? (
              <div className="flex flex-col items-center gap-3 px-6 py-10 text-center">
                <div className="grid h-14 w-14 place-items-center rounded-full bg-success-muted text-success">
                  <Check className="h-7 w-7" />
                </div>
                <p className="text-sm font-medium text-text-primary">{t('savedTitle')}</p>
                <p className="text-xs text-text-secondary">{t('savedHint')}</p>
                <div className="mt-2 flex gap-2">
                  <Link
                    href="/feedback"
                    onClick={onClose}
                    className="inline-flex items-center gap-1.5 rounded-btn bg-accent px-3.5 py-2 text-xs font-semibold text-white transition-colors hover:bg-accent-hover"
                  >
                    <ExternalLink className="h-3.5 w-3.5" />
                    {t('openBoard')}
                  </Link>
                  <Button size="sm" variant="secondary" onClick={onClose}>
                    {t('close')}
                  </Button>
                </div>
              </div>
            ) : (
              <div className="min-h-0 flex-1 overflow-y-auto px-5 py-4">
                {/* Preview do print + desenho */}
                {previewUrl ? (
                  <div className="mb-4 overflow-hidden rounded-card border border-border bg-surface">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={previewUrl} alt={t('previewAlt')} className="max-h-56 w-full object-contain" />
                  </div>
                ) : (
                  <div className="mb-4 flex items-center gap-2 rounded-btn border border-border bg-surface px-3 py-2 text-xs text-text-muted">
                    <AlertCircle className="h-4 w-4" />
                    {t('noShot')}
                  </div>
                )}

                {/* Contexto do elemento */}
                {draft.target && (
                  <div className="mb-3 inline-flex max-w-full items-center gap-1.5 truncate rounded-full border border-accent/30 bg-accent/5 px-2.5 py-1 text-[11px] text-accent">
                    <span className="font-mono">{`<${draft.target.tag}>`}</span>
                    {draft.target.label ? <span className="truncate opacity-80">· {draft.target.label}</span> : null}
                  </div>
                )}

                {/* Nota */}
                <label className="mb-1 block text-xs font-medium text-text-secondary">{t('noteLabel')}</label>
                <textarea
                  ref={textareaRef}
                  value={note}
                  onChange={(e) => setNote(e.target.value)}
                  onKeyDown={(e) => {
                    if ((e.metaKey || e.ctrlKey) && e.key === 'Enter') submit()
                  }}
                  rows={4}
                  placeholder={t('notePlaceholder')}
                  className="w-full resize-none rounded-card border border-border bg-surface px-3 py-2 text-sm text-text-primary placeholder:text-text-muted focus:border-accent/50 focus:outline-none"
                />

                {/* Tema (sugerido por IA quando vazio) */}
                <label className="mb-1 mt-3 block text-xs font-medium text-text-secondary">{t('themeLabel')}</label>
                <div className="relative">
                  <Sparkles className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-accent/60" />
                  <input
                    value={theme}
                    onChange={(e) => setTheme(e.target.value)}
                    placeholder={t('themePlaceholder')}
                    className="w-full rounded-card border border-border bg-surface py-2 pl-9 pr-3 text-sm text-text-primary placeholder:text-text-muted focus:border-accent/50 focus:outline-none"
                  />
                </div>

                {create.isError && (
                  <div className="mt-3 flex items-start gap-2 rounded-btn border border-error/30 bg-error-muted px-3 py-2 text-xs text-error">
                    <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
                    <span>{t('submitError')}</span>
                  </div>
                )}
              </div>
            )}

            {!done && (
              <footer className="flex gap-2 border-t border-border px-5 py-3">
                <Button onClick={submit} isLoading={create.isPending} disabled={!note.trim()} className="flex-1">
                  {!create.isPending && <Check className="h-4 w-4" />}
                  {t('submit')}
                </Button>
                <Button variant="secondary" onClick={onClose} disabled={create.isPending}>
                  {t('cancel')}
                </Button>
              </footer>
            )}
            {create.isPending && (
              <div className="pointer-events-none absolute inset-x-0 top-0 flex justify-center pt-16">
                <span className="inline-flex items-center gap-2 rounded-full bg-content-bg/90 px-3 py-1.5 text-xs text-text-secondary shadow">
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                  {t('uploading')}
                </span>
              </div>
            )}
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>,
    document.body,
  )
}
