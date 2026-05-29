'use client'

import { useCallback, useEffect, useRef, useState } from 'react'
import { AnimatePresence, motion } from 'framer-motion'
import { useLocale, useTranslations } from 'next-intl'
import {
  Sparkles,
  X,
  Send,
  Plus,
  History,
  Trash2,
  MessageSquare,
  Check,
  Loader2,
  Wrench,
  AlertCircle,
  SquareDashedMousePointer,
} from 'lucide-react'
import { cn } from '@/lib/utils/cn'
import { Button } from '@/components/ui/Button'
import { useAgent } from '@/lib/queries/useAgent'
import { FeedbackPicker, type FeedbackTarget } from './FeedbackPicker'

/** Data relativa curta e localizada (ex.: "há 2 horas"). */
function relativeTime(iso: string, locale: string): string {
  const diff = new Date(iso).getTime() - Date.now()
  const abs = Math.abs(diff)
  const rtf = new Intl.RelativeTimeFormat(locale, { numeric: 'auto' })
  const MIN = 60_000
  const HR = 3_600_000
  const DAY = 86_400_000
  if (abs < HR) return rtf.format(Math.round(diff / MIN), 'minute')
  if (abs < DAY) return rtf.format(Math.round(diff / HR), 'hour')
  return rtf.format(Math.round(diff / DAY), 'day')
}

/** Render mínimo: **negrito** + quebras de linha. Sem dependência de markdown. */
function RichText({ text }: { text: string }) {
  return (
    <>
      {text.split('\n').map((line, i) => {
        const parts = line.split(/(\*\*[^*]+\*\*)/g)
        return (
          <span key={i} className="block">
            {parts.map((p, j) =>
              p.startsWith('**') && p.endsWith('**') ? (
                <strong key={j} className="font-semibold text-text-primary">
                  {p.slice(2, -2)}
                </strong>
              ) : (
                <span key={j}>{p}</span>
              ),
            )}
          </span>
        )
      })}
    </>
  )
}

export function AgentChat() {
  const t = useTranslations('agent')
  const locale = useLocale()
  const [open, setOpen] = useState(false)
  const [showHistory, setShowHistory] = useState(false)
  const [input, setInput] = useState('')
  const [feedbackMode, setFeedbackMode] = useState(false)
  const [target, setTarget] = useState<FeedbackTarget | null>(null)
  const {
    messages,
    pending,
    loading,
    error,
    send,
    confirm,
    cancel,
    hasConversation,
    threadId,
    threads,
    threadsLoading,
    newThread,
    openThread,
    deleteThread,
  } = useAgent()

  const scrollRef = useRef<HTMLDivElement>(null)
  const inputRef = useRef<HTMLTextAreaElement>(null)

  const TEXTAREA_MAX_PX = 128 // max-h-32

  const syncTextareaHeight = useCallback(() => {
    const el = inputRef.current
    if (!el) return
    el.style.height = 'auto'
    const next = Math.min(el.scrollHeight, TEXTAREA_MAX_PX)
    el.style.height = `${next}px`
    el.style.overflowY = el.scrollHeight > TEXTAREA_MAX_PX ? 'auto' : 'hidden'
  }, [])

  useEffect(() => {
    scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: 'smooth' })
  }, [messages.length, pending, loading])

  useEffect(() => {
    if (!open) return
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false)
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [open])

  useEffect(() => {
    if (open) setTimeout(() => inputRef.current?.focus(), 280)
  }, [open])

  // Após escolher um elemento, o painel reabre — foca o campo para escrever a opinião.
  useEffect(() => {
    if (target && open) setTimeout(() => inputRef.current?.focus(), 320)
  }, [target, open])

  useEffect(() => {
    syncTextareaHeight()
  }, [input, open, syncTextareaHeight])

  /** Prefixa a mensagem com o contexto do elemento escolhido no modo feedback. */
  function withFeedbackContext(text: string, el: FeedbackTarget): string {
    const page = typeof window !== 'undefined' ? window.location.pathname : ''
    const lines = [
      `[${t('feedbackContextTitle')}]`,
      `${t('feedbackLabelElement')}: <${el.tag}>${el.label ? ` “${el.label}”` : ''}`,
      `${t('feedbackLabelSelector')}: ${el.selector}`,
      ...(page ? [`${t('feedbackLabelPage')}: ${page}`] : []),
    ]
    return `${lines.join('\n')}\n\n${text}`.trim()
  }

  function handleSend() {
    if (loading || pending) return
    const text = input.trim()
    if (!text && !target) return
    send(target ? withFeedbackContext(text, target) : text)
    setInput('')
    setTarget(null)
  }

  const suggestions = (t.raw('suggestions') as string[]) ?? []

  return (
    <>
      {/* Launcher flutuante */}
      <AnimatePresence>
        {!open && (
          <motion.button
            type="button"
            onClick={() => setOpen(true)}
            aria-label={t('open')}
            initial={{ scale: 0, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0, opacity: 0 }}
            whileHover={{ scale: 1.06 }}
            whileTap={{ scale: 0.94 }}
            transition={{ type: 'spring', stiffness: 420, damping: 26 }}
            className="fixed bottom-6 right-6 z-40 grid h-14 w-14 place-items-center rounded-full bg-accent text-white shadow-lg shadow-accent/30 ring-1 ring-white/20"
          >
            <span className="absolute inset-0 animate-ping rounded-full bg-accent/40 [animation-duration:2.5s]" />
            <Sparkles className="relative h-6 w-6" />
          </motion.button>
        )}
      </AnimatePresence>

      {/* Drawer + backdrop (oculto enquanto se escolhe um elemento) */}
      <AnimatePresence>
        {open && !feedbackMode && (
          <>
            <motion.div
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              onClick={() => setOpen(false)}
              className="fixed inset-0 z-40 bg-black/30 backdrop-blur-sm"
            />
            <motion.aside
              data-ox-agent-panel
              role="dialog"
              aria-label={t('title')}
              initial={{ x: '100%' }}
              animate={{ x: 0 }}
              exit={{ x: '100%' }}
              transition={{ type: 'spring', stiffness: 320, damping: 34 }}
              className="fixed bottom-0 right-0 top-0 z-50 flex w-full flex-col border-l border-border bg-content-bg sm:w-[420px]"
            >
              {/* Cabeçalho com atmosfera de gradiente */}
              <header className="relative overflow-hidden border-b border-border px-5 py-4">
                <div className="pointer-events-none absolute -right-10 -top-16 h-40 w-40 rounded-full bg-accent/20 blur-3xl" />
                <div className="relative flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    <div className="grid h-9 w-9 place-items-center rounded-btn bg-accent/15 text-accent ring-1 ring-accent/20">
                      <Sparkles className="h-5 w-5" />
                    </div>
                    <div>
                      <h2 className="text-sm font-semibold leading-tight text-text-primary">
                        {t('title')}
                      </h2>
                      <p className="font-mono text-[10px] uppercase tracking-[0.18em] text-text-muted">
                        {t('subtitle')}
                      </p>
                    </div>
                  </div>
                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => {
                        newThread()
                        setShowHistory(false)
                      }}
                      aria-label={t('newChat')}
                      className="grid h-8 w-8 place-items-center rounded-btn text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary"
                    >
                      <Plus className="h-4 w-4" />
                    </button>
                    <button
                      type="button"
                      onClick={() => setShowHistory((v) => !v)}
                      aria-label={t('history')}
                      className={cn(
                        'grid h-8 w-8 place-items-center rounded-btn transition-colors hover:bg-surface-hover hover:text-text-primary',
                        showHistory ? 'bg-surface-hover text-accent' : 'text-text-muted',
                      )}
                    >
                      <History className="h-4 w-4" />
                    </button>
                    <button
                      type="button"
                      onClick={() => setOpen(false)}
                      aria-label={t('close')}
                      className="grid h-8 w-8 place-items-center rounded-btn text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary"
                    >
                      <X className="h-4 w-4" />
                    </button>
                  </div>
                </div>
              </header>

              {/* Painel de histórico de conversas */}
              <AnimatePresence>
                {showHistory && (
                  <motion.div
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                    className="flex min-h-0 flex-1 flex-col"
                  >
                    <div className="flex items-center justify-between border-b border-border px-5 py-3">
                      <p className="text-xs font-medium text-text-secondary">
                        {t('historyTitle')}
                      </p>
                      <button
                        type="button"
                        onClick={() => {
                          newThread()
                          setShowHistory(false)
                        }}
                        className="inline-flex items-center gap-1.5 rounded-btn bg-accent/10 px-2.5 py-1.5 text-xs font-medium text-accent transition-colors hover:bg-accent/20"
                      >
                        <Plus className="h-3.5 w-3.5" />
                        {t('newChat')}
                      </button>
                    </div>
                    <div className="min-h-0 flex-1 space-y-1 overflow-y-auto px-3 py-3">
                      {threadsLoading && (
                        <p className="px-2 py-4 text-xs text-text-muted">{t('loadingThreads')}</p>
                      )}
                      {!threadsLoading && threads.length === 0 && (
                        <p className="px-2 py-10 text-center text-xs text-text-muted">
                          {t('noThreads')}
                        </p>
                      )}
                      {threads.map((th) => (
                        <div
                          key={th.id}
                          className={cn(
                            'group flex items-center gap-2 rounded-btn px-2.5 py-2 transition-colors hover:bg-surface-hover',
                            th.id === threadId && 'bg-surface-hover',
                          )}
                        >
                          <button
                            type="button"
                            onClick={() => {
                              void openThread(th.id)
                              setShowHistory(false)
                            }}
                            className="flex min-w-0 flex-1 items-center gap-2.5 text-left"
                          >
                            <MessageSquare className="h-4 w-4 shrink-0 text-text-muted" />
                            <span className="min-w-0 flex-1">
                              <span className="block truncate text-xs font-medium text-text-primary">
                                {th.title}
                              </span>
                              <span className="block text-[10px] text-text-muted">
                                {relativeTime(th.updatedAt, locale)}
                              </span>
                            </span>
                          </button>
                          <button
                            type="button"
                            onClick={() => void deleteThread(th.id)}
                            aria-label={t('deleteChat')}
                            className="grid h-7 w-7 shrink-0 place-items-center rounded-btn text-text-muted opacity-0 transition-all hover:bg-error-muted hover:text-error group-hover:opacity-100"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                          </button>
                        </div>
                      ))}
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>

              {/* Corpo do chat (oculto enquanto o histórico está aberto) */}
              {!showHistory && (
              <>
              {/* Mensagens */}
              <div ref={scrollRef} className="flex-1 space-y-4 overflow-y-auto px-5 py-5">
                {!hasConversation && (
                  <div className="flex h-full flex-col justify-center">
                    <div className="mb-4 text-center">
                      <div className="mx-auto mb-3 grid h-12 w-12 place-items-center rounded-full bg-accent/10 text-accent">
                        <Sparkles className="h-6 w-6" />
                      </div>
                      <p className="text-sm font-medium text-text-primary">{t('emptyTitle')}</p>
                      <p className="mt-1 text-xs text-text-secondary">{t('emptyHint')}</p>
                    </div>
                    <div className="space-y-2">
                      {suggestions.map((s, i) => (
                        <button
                          key={i}
                          type="button"
                          onClick={() => send(s)}
                          className="w-full rounded-card border border-border bg-surface px-3 py-2.5 text-left text-xs text-text-secondary transition-colors hover:border-accent/40 hover:bg-surface-hover hover:text-text-primary"
                        >
                          {s}
                        </button>
                      ))}
                    </div>
                  </div>
                )}

                {messages.map((m) =>
                  m.toolName ? (
                    <div
                      key={m.id}
                      className="flex items-center gap-2 text-xs text-text-muted"
                    >
                      <Wrench className="h-3.5 w-3.5" />
                      <span className="font-mono">{t('usingTool', { tool: m.toolName })}</span>
                    </div>
                  ) : (
                    <motion.div
                      key={m.id}
                      initial={{ opacity: 0, y: 8 }}
                      animate={{ opacity: 1, y: 0 }}
                      transition={{ duration: 0.2 }}
                      className={cn('flex', m.role === 'user' ? 'justify-end' : 'justify-start')}
                    >
                      <div
                        className={cn(
                          'max-w-[85%] rounded-card px-3.5 py-2.5 text-sm leading-relaxed',
                          m.role === 'user'
                            ? 'bg-accent text-white'
                            : 'border border-border bg-surface text-text-secondary',
                        )}
                      >
                        <RichText text={m.text} />
                      </div>
                    </motion.div>
                  ),
                )}

                {loading && (
                  <div className="flex justify-start">
                    <div className="flex items-center gap-2 rounded-card border border-border bg-surface px-3.5 py-2.5 text-text-muted">
                      <Loader2 className="h-4 w-4 animate-spin" />
                      <span className="text-xs">{t('thinking')}</span>
                    </div>
                  </div>
                )}
              </div>

              {/* Erro */}
              {error && (
                <div className="mx-5 mb-2 flex items-start gap-2 rounded-btn border border-error/30 bg-error-muted px-3 py-2 text-xs text-error">
                  <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
                  <span>{error}</span>
                </div>
              )}

              {/* Card de confirmação de ação */}
              <AnimatePresence>
                {pending && (
                  <motion.div
                    initial={{ opacity: 0, y: 12 }}
                    animate={{ opacity: 1, y: 0 }}
                    exit={{ opacity: 0, y: 12 }}
                    className="mx-5 mb-3 overflow-hidden rounded-card border border-border bg-surface shadow-sm"
                  >
                    <div className="border-l-2 border-accent px-4 py-3">
                      <p className="mb-1 font-mono text-[10px] uppercase tracking-[0.18em] text-accent">
                        {t('confirmLabel')}
                      </p>
                      <div className="space-y-0.5 text-xs text-text-secondary">
                        <RichText text={pending.summary || t('confirmGeneric')} />
                      </div>
                    </div>
                    <div className="flex gap-2 border-t border-border px-4 py-3">
                      <Button
                        size="sm"
                        onClick={confirm}
                        isLoading={loading}
                        className="flex-1"
                      >
                        <Check className="h-4 w-4" />
                        {t('confirm')}
                      </Button>
                      <Button
                        size="sm"
                        variant="secondary"
                        onClick={cancel}
                        disabled={loading}
                        className="flex-1"
                      >
                        {t('cancel')}
                      </Button>
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>

              {/* Input */}
              <div className="border-t border-border bg-content-bg p-3">
                {/* Chip do elemento escolhido no modo feedback */}
                <AnimatePresence>
                  {target && (
                    <motion.div
                      initial={{ opacity: 0, y: 6, height: 0 }}
                      animate={{ opacity: 1, y: 0, height: 'auto' }}
                      exit={{ opacity: 0, y: 6, height: 0 }}
                      className="mb-2 flex items-center gap-2 overflow-hidden rounded-btn border border-accent/30 bg-accent/5 px-2.5 py-1.5"
                    >
                      <SquareDashedMousePointer className="h-3.5 w-3.5 shrink-0 text-accent" />
                      <span className="min-w-0 flex-1 truncate text-xs">
                        <span className="mr-1.5 font-mono text-[10px] uppercase tracking-wider text-accent/80">
                          {t('feedbackOn')}
                        </span>
                        <span className="font-mono text-text-primary">{`<${target.tag}>`}</span>
                        {target.label ? (
                          <span className="text-text-secondary"> {target.label}</span>
                        ) : null}
                      </span>
                      <button
                        type="button"
                        onClick={() => setTarget(null)}
                        aria-label={t('feedbackRemove')}
                        className="grid h-6 w-6 shrink-0 place-items-center rounded text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary"
                      >
                        <X className="h-3.5 w-3.5" />
                      </button>
                    </motion.div>
                  )}
                </AnimatePresence>

                <div className="flex items-end gap-2 rounded-card border border-border bg-surface px-3 py-2 focus-within:border-accent/50">
                  <button
                    type="button"
                    onClick={() => setFeedbackMode(true)}
                    disabled={!!pending}
                    aria-label={t('feedbackTooltip')}
                    title={t('feedbackTooltip')}
                    className={cn(
                      'grid h-8 w-8 shrink-0 place-items-center rounded-btn transition-colors',
                      target
                        ? 'bg-accent/15 text-accent'
                        : 'text-text-muted hover:bg-surface-hover hover:text-text-primary',
                      pending && 'cursor-not-allowed opacity-40',
                    )}
                  >
                    <SquareDashedMousePointer className="h-4 w-4" />
                  </button>
                  <textarea
                    ref={inputRef}
                    value={input}
                    onChange={(e) => {
                      setInput(e.target.value)
                      requestAnimationFrame(syncTextareaHeight)
                    }}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter' && !e.shiftKey) {
                        e.preventDefault()
                        handleSend()
                      }
                    }}
                    rows={1}
                    placeholder={
                      pending
                        ? t('placeholderPending')
                        : target
                          ? t('feedbackPlaceholder')
                          : t('placeholder')
                    }
                    disabled={!!pending}
                    className="max-h-32 min-h-[24px] flex-1 resize-none bg-transparent text-sm text-text-primary placeholder:text-text-muted focus:outline-none disabled:opacity-50"
                  />
                  <button
                    type="button"
                    onClick={handleSend}
                    disabled={(!input.trim() && !target) || loading || !!pending}
                    aria-label={t('send')}
                    className="grid h-8 w-8 shrink-0 place-items-center rounded-btn bg-accent text-white transition-opacity hover:bg-accent-hover disabled:opacity-40"
                  >
                    <Send className="h-4 w-4" />
                  </button>
                </div>
              </div>
              </>
              )}
            </motion.aside>
          </>
        )}
      </AnimatePresence>

      {/* Modo feedback: seletor de elementos da tela */}
      <FeedbackPicker
        active={feedbackMode}
        onPick={(t) => {
          setTarget(t)
          setFeedbackMode(false)
        }}
        onCancel={() => setFeedbackMode(false)}
        labels={{
          picking: t('feedbackPicking'),
          esc: t('feedbackEsc'),
          cancel: t('feedbackCancel'),
        }}
      />
    </>
  )
}
