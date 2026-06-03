'use client'

import { useCallback, useEffect, useRef, useState } from 'react'
import { AnimatePresence, motion, useMotionValue, animate } from 'framer-motion'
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
  ImagePlus,
  Mic,
  Square,
} from 'lucide-react'
import { cn } from '@/lib/utils/cn'
import { Link, usePathname } from '@/i18n/navigation'
import { Button } from '@/components/ui/Button'
import { useAgent } from '@/lib/queries/useAgent'
import { FeedbackPicker, type FeedbackDraft } from './FeedbackPicker'
import { FeedbackComposer } from './FeedbackComposer'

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

/** Render mínimo: **negrito**, links [texto](href) e quebras de linha. Sem dependência de markdown. */
const TOKEN_RE = /(\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\))/g
const LINK_RE = /^\[([^\]]+)\]\(([^)]+)\)$/

function RichText({ text, onNavigate }: { text: string; onNavigate?: () => void }) {
  return (
    <>
      {text.split('\n').map((line, i) => {
        const parts = line.split(TOKEN_RE)
        return (
          <span key={i} className="block">
            {parts.map((p, j) => {
              if (p.startsWith('**') && p.endsWith('**')) {
                return (
                  <strong key={j} className="font-semibold text-text-primary">
                    {p.slice(2, -2)}
                  </strong>
                )
              }
              const link = p.match(LINK_RE)
              if (link) {
                const [, label, href] = link
                const internal = href.startsWith('/')
                const cls =
                  'font-medium underline decoration-current/40 underline-offset-2 transition-colors hover:decoration-current'
                return internal ? (
                  <Link key={j} href={href} onClick={onNavigate} className={cls}>
                    {label}
                  </Link>
                ) : (
                  <a key={j} href={href} target="_blank" rel="noreferrer" className={cls}>
                    {label}
                  </a>
                )
              }
              return <span key={j}>{p}</span>
            })}
          </span>
        )
      })}
    </>
  )
}

/** Imagem anexada ao input: preview local imediato + URL pública após upload. */
interface Attachment {
  id: string
  previewUrl: string
  url: string | null
  status: 'uploading' | 'done' | 'error'
}

const MAX_ATTACHMENTS = 4

/** Launcher arrastável: tamanho (h-14/w-14), margem das bordas e chave de persistência. */
const LAUNCHER_SIZE = 56
const LAUNCHER_PAD = 24
const LAUNCHER_POS_KEY = 'ox-admin:agent-launcher-pos'

export function AgentChat() {
  const t = useTranslations('agent')
  const locale = useLocale()
  const pathname = usePathname()
  // No Dispatch (/matching) a bandeja inferior tem controles (dropdown de obras +
  // chevron de recolher) no canto inferior direito; sobe o launcher para não os cobrir.
  const onDispatch = pathname === '/matching' || pathname.startsWith('/matching/')
  const [open, setOpen] = useState(false)
  const [showHistory, setShowHistory] = useState(false)
  const [input, setInput] = useState('')
  const [feedbackMode, setFeedbackMode] = useState(false)
  const [feedbackDraft, setFeedbackDraft] = useState<FeedbackDraft | null>(null)
  const {
    messages,
    pending,
    loading,
    error,
    send,
    uploadImage,
    transcribe,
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

  const [attachments, setAttachments] = useState<Attachment[]>([])
  const [dragging, setDragging] = useState(false)
  const [recording, setRecording] = useState(false)
  const [transcribing, setTranscribing] = useState(false)
  const [mediaError, setMediaError] = useState<string | null>(null)

  const scrollRef = useRef<HTMLDivElement>(null)
  const inputRef = useRef<HTMLTextAreaElement>(null)
  const fileInputRef = useRef<HTMLInputElement>(null)
  const recorderRef = useRef<MediaRecorder | null>(null)
  const chunksRef = useRef<Blob[]>([])
  const dragDepth = useRef(0)

  // --- Launcher arrastável (posição persistida; snap horizontal à borda mais próxima) ---
  const launcherX = useMotionValue(0)
  const launcherY = useMotionValue(0)
  const launcherDragged = useRef(false)
  const [launcherReady, setLauncherReady] = useState(false)
  const [viewport, setViewport] = useState({ w: 0, h: 0 })

  /** Cola na borda horizontal mais próxima e mantém o eixo vertical dentro da viewport. */
  const snapLauncher = useCallback(
    (vw: number, vh: number) => {
      const maxX = Math.max(LAUNCHER_PAD, vw - LAUNCHER_SIZE - LAUNCHER_PAD)
      const maxY = Math.max(LAUNCHER_PAD, vh - LAUNCHER_SIZE - LAUNCHER_PAD)
      const nx = launcherX.get() + LAUNCHER_SIZE / 2 < vw / 2 ? LAUNCHER_PAD : maxX
      const ny = Math.min(Math.max(launcherY.get(), LAUNCHER_PAD), maxY)
      return { nx, ny }
    },
    [launcherX, launcherY],
  )

  // Posição inicial: localStorage ou canto inferior direito (acima da bandeja no Dispatch).
  useEffect(() => {
    const vw = window.innerWidth
    const vh = window.innerHeight
    let stored: { x: number; y: number } | null = null
    try {
      const raw = localStorage.getItem(LAUNCHER_POS_KEY)
      const parsed = raw ? JSON.parse(raw) : null
      if (parsed && typeof parsed.x === 'number' && typeof parsed.y === 'number') stored = parsed
    } catch {
      /* localStorage indisponível: usa o default */
    }
    if (stored) {
      launcherX.set(stored.x)
      launcherY.set(stored.y)
    } else {
      launcherX.set(vw - LAUNCHER_SIZE - LAUNCHER_PAD)
      launcherY.set(vh - LAUNCHER_SIZE - (onDispatch ? 96 : LAUNCHER_PAD))
    }
    const { nx, ny } = snapLauncher(vw, vh)
    launcherX.set(nx)
    launcherY.set(ny)
    setViewport({ w: vw, h: vh })
    setLauncherReady(true)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // Reposiciona ao redimensionar a janela para o launcher nunca ficar fora de vista.
  useEffect(() => {
    const onResize = () => {
      const vw = window.innerWidth
      const vh = window.innerHeight
      setViewport({ w: vw, h: vh })
      const { nx, ny } = snapLauncher(vw, vh)
      launcherX.set(nx)
      launcherY.set(ny)
    }
    window.addEventListener('resize', onResize)
    return () => window.removeEventListener('resize', onResize)
  }, [snapLauncher, launcherX, launcherY])

  const handleLauncherDragEnd = useCallback(() => {
    const { nx, ny } = snapLauncher(window.innerWidth, window.innerHeight)
    animate(launcherX, nx, { type: 'spring', stiffness: 400, damping: 32 })
    animate(launcherY, ny, { type: 'spring', stiffness: 400, damping: 32 })
    try {
      localStorage.setItem(LAUNCHER_POS_KEY, JSON.stringify({ x: nx, y: ny }))
    } catch {
      /* ignora falha de persistência */
    }
  }, [snapLauncher, launcherX, launcherY])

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

  useEffect(() => {
    syncTextareaHeight()
  }, [input, open, syncTextareaHeight])

  const uploading = attachments.some((a) => a.status === 'uploading')

  /** Aceita ficheiros de imagem (botão, colar ou arrastar), faz upload e mostra thumbnail. */
  const addFiles = useCallback(
    (files: File[]) => {
      const images = files.filter((f) => f.type.startsWith('image/'))
      if (images.length === 0) return
      setMediaError(null)
      setAttachments((prev) => {
        const room = MAX_ATTACHMENTS - prev.length
        if (room <= 0) {
          setMediaError(t('attachLimit', { max: MAX_ATTACHMENTS }))
          return prev
        }
        const accepted = images.slice(0, room)
        const next = accepted.map<Attachment>((file) => {
          const id = `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`
          const previewUrl = URL.createObjectURL(file)
          // Upload assíncrono; atualiza o estado do anexo quando terminar.
          uploadImage(file)
            .then((url) =>
              setAttachments((cur) =>
                cur.map((a) => (a.id === id ? { ...a, url, status: 'done' } : a)),
              ),
            )
            .catch(() => {
              setAttachments((cur) =>
                cur.map((a) => (a.id === id ? { ...a, status: 'error' } : a)),
              )
              setMediaError(t('attachError'))
            })
          return { id, previewUrl, url: null, status: 'uploading' }
        })
        return [...prev, ...next]
      })
    },
    [t, uploadImage],
  )

  const removeAttachment = useCallback((id: string) => {
    setAttachments((prev) => {
      const found = prev.find((a) => a.id === id)
      if (found) URL.revokeObjectURL(found.previewUrl)
      return prev.filter((a) => a.id !== id)
    })
  }, [])

  // Liberta os object URLs ao desmontar.
  useEffect(() => {
    return () => attachments.forEach((a) => URL.revokeObjectURL(a.previewUrl))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  /** Grava voz com o MediaRecorder e transcreve no fim, pousando o texto no input. */
  const toggleRecording = useCallback(async () => {
    if (transcribing) return
    if (recording) {
      recorderRef.current?.stop()
      return
    }
    if (typeof navigator === 'undefined' || !navigator.mediaDevices?.getUserMedia) {
      setMediaError(t('micUnsupported'))
      return
    }
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true })
      const mime = MediaRecorder.isTypeSupported('audio/webm') ? 'audio/webm' : ''
      const recorder = new MediaRecorder(stream, mime ? { mimeType: mime } : undefined)
      chunksRef.current = []
      recorder.ondataavailable = (e) => {
        if (e.data.size > 0) chunksRef.current.push(e.data)
      }
      recorder.onstop = async () => {
        stream.getTracks().forEach((tr) => tr.stop())
        setRecording(false)
        const blob = new Blob(chunksRef.current, { type: mime || 'audio/webm' })
        if (blob.size === 0) return
        setTranscribing(true)
        setMediaError(null)
        try {
          const text = await transcribe(blob)
          if (text) {
            setInput((prev) => (prev ? `${prev} ${text}` : text))
            setTimeout(() => inputRef.current?.focus(), 0)
          }
        } catch {
          setMediaError(t('micError'))
        } finally {
          setTranscribing(false)
        }
      }
      recorderRef.current = recorder
      recorder.start()
      setRecording(true)
      setMediaError(null)
    } catch {
      setMediaError(t('micDenied'))
    }
  }, [recording, transcribing, transcribe, t])

  function handleSend() {
    if (loading || pending || uploading) return
    const text = input.trim()
    const images = attachments.filter((a) => a.status === 'done' && a.url).map((a) => a.url as string)
    if (!text && images.length === 0) return
    send(text, images)
    setInput('')
    attachments.forEach((a) => URL.revokeObjectURL(a.previewUrl))
    setAttachments([])
  }

  const suggestions = (t.raw('suggestions') as string[]) ?? []

  return (
    <>
      {/* Launcher flutuante arrastável (posição persistida; snap à borda) */}
      <AnimatePresence>
        {!open && launcherReady && (
          <motion.button
            type="button"
            drag
            dragMomentum={false}
            dragElastic={0.08}
            dragConstraints={{
              left: LAUNCHER_PAD,
              top: LAUNCHER_PAD,
              right: Math.max(LAUNCHER_PAD, viewport.w - LAUNCHER_SIZE - LAUNCHER_PAD),
              bottom: Math.max(LAUNCHER_PAD, viewport.h - LAUNCHER_SIZE - LAUNCHER_PAD),
            }}
            onPointerDown={() => {
              launcherDragged.current = false
            }}
            onDrag={() => {
              launcherDragged.current = true
            }}
            onDragEnd={handleLauncherDragEnd}
            onClick={() => {
              // Distingue clique de arrasto: só abre se não houve deslocamento.
              if (!launcherDragged.current) setOpen(true)
            }}
            style={{ x: launcherX, y: launcherY, touchAction: 'none' }}
            aria-label={t('open')}
            initial={{ scale: 0, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0, opacity: 0 }}
            whileHover={{ scale: 1.06 }}
            whileTap={{ scale: 0.94 }}
            whileDrag={{ scale: 1.1, cursor: 'grabbing' }}
            transition={{ type: 'spring', stiffness: 420, damping: 26 }}
            className="fixed left-0 top-0 z-[200] grid h-14 w-14 cursor-grab touch-none place-items-center rounded-full bg-accent text-white shadow-lg shadow-accent/30 ring-1 ring-white/20"
          >
            <span className="pointer-events-none absolute inset-0 animate-ping rounded-full bg-accent/40 [animation-duration:2.5s]" />
            <Sparkles className="pointer-events-none relative h-6 w-6" />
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
              className="fixed inset-0 z-[200] bg-black/30 backdrop-blur-sm"
            />
            <motion.aside
              data-ox-agent-panel
              role="dialog"
              aria-label={t('title')}
              initial={{ x: '100%' }}
              animate={{ x: 0 }}
              exit={{ x: '100%' }}
              transition={{ type: 'spring', stiffness: 320, damping: 34 }}
              onDragEnter={(e) => {
                e.preventDefault()
                dragDepth.current += 1
                if (e.dataTransfer?.types?.includes('Files')) setDragging(true)
              }}
              onDragOver={(e) => e.preventDefault()}
              onDragLeave={(e) => {
                e.preventDefault()
                dragDepth.current -= 1
                if (dragDepth.current <= 0) setDragging(false)
              }}
              onDrop={(e) => {
                e.preventDefault()
                dragDepth.current = 0
                setDragging(false)
                const files = Array.from(e.dataTransfer?.files ?? [])
                if (files.length) addFiles(files)
              }}
              className="fixed bottom-0 right-0 top-0 z-[201] flex w-full flex-col border-l border-border bg-content-bg sm:w-[420px]"
            >
              {/* Overlay de arrastar imagem para o chat */}
              <AnimatePresence>
                {dragging && (
                  <motion.div
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                    className="pointer-events-none absolute inset-2.5 z-[202] grid place-items-center rounded-card border-2 border-dashed border-accent bg-content-bg/80 backdrop-blur-sm"
                  >
                    <div className="flex flex-col items-center gap-2 text-accent">
                      <ImagePlus className="h-8 w-8" />
                      <span className="text-sm font-medium">{t('dropHere')}</span>
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>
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
                          'max-w-[85%] overflow-hidden rounded-card text-sm leading-relaxed',
                          m.role === 'user'
                            ? 'bg-accent text-white'
                            : 'border border-border bg-surface text-text-secondary',
                          m.images?.length ? 'p-1.5' : 'px-3.5 py-2.5',
                        )}
                      >
                        {m.images?.length ? (
                          <div
                            className={cn(
                              'grid gap-1',
                              m.images.length > 1 ? 'grid-cols-2' : 'grid-cols-1',
                            )}
                          >
                            {m.images.map((src, k) => (
                              // eslint-disable-next-line @next/next/no-img-element
                              <img
                                key={k}
                                src={src}
                                alt=""
                                className="max-h-44 w-full rounded-[10px] object-cover ring-1 ring-white/15"
                              />
                            ))}
                          </div>
                        ) : null}
                        {m.text ? (
                          <div className={cn(m.images?.length && 'px-2 pb-1 pt-2')}>
                            <RichText
                              text={m.text}
                              onNavigate={m.role === 'assistant' ? () => setOpen(false) : undefined}
                            />
                          </div>
                        ) : null}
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
              {(error || mediaError) && (
                <div className="mx-5 mb-2 flex items-start gap-2 rounded-btn border border-error/30 bg-error-muted px-3 py-2 text-xs text-error">
                  <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
                  <span>{error || mediaError}</span>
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
                {/* Thumbnails das imagens anexadas */}
                <AnimatePresence>
                  {attachments.length > 0 && (
                    <motion.div
                      initial={{ opacity: 0, height: 0 }}
                      animate={{ opacity: 1, height: 'auto' }}
                      exit={{ opacity: 0, height: 0 }}
                      className="mb-2 flex flex-wrap gap-2 overflow-hidden"
                    >
                      {attachments.map((a) => (
                        <div
                          key={a.id}
                          className="group relative h-16 w-16 overflow-hidden rounded-btn border border-border bg-surface"
                        >
                          {/* eslint-disable-next-line @next/next/no-img-element */}
                          <img src={a.previewUrl} alt="" className="h-full w-full object-cover" />
                          {a.status === 'uploading' && (
                            <div className="absolute inset-0 grid place-items-center bg-content-bg/60">
                              <Loader2 className="h-4 w-4 animate-spin text-accent" />
                            </div>
                          )}
                          {a.status === 'error' && (
                            <div className="absolute inset-0 grid place-items-center bg-error-muted/80">
                              <AlertCircle className="h-4 w-4 text-error" />
                            </div>
                          )}
                          <button
                            type="button"
                            onClick={() => removeAttachment(a.id)}
                            aria-label={t('attachRemove')}
                            className="absolute right-0.5 top-0.5 grid h-5 w-5 place-items-center rounded-full bg-content-bg/90 text-text-secondary opacity-0 shadow-sm transition-opacity hover:text-text-primary group-hover:opacity-100"
                          >
                            <X className="h-3 w-3" />
                          </button>
                        </div>
                      ))}
                    </motion.div>
                  )}
                </AnimatePresence>

                <input
                  ref={fileInputRef}
                  type="file"
                  accept="image/*"
                  multiple
                  className="hidden"
                  onChange={(e) => {
                    const files = Array.from(e.target.files ?? [])
                    if (files.length) addFiles(files)
                    e.target.value = ''
                  }}
                />

                <div className="flex items-end gap-1.5 rounded-card border border-border bg-surface px-2.5 py-2 focus-within:border-accent/50">
                  <button
                    type="button"
                    onClick={() => setFeedbackMode(true)}
                    disabled={!!pending}
                    aria-label={t('feedbackTooltip')}
                    title={t('feedbackTooltip')}
                    className={cn(
                      'grid h-8 w-8 shrink-0 place-items-center rounded-btn text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary',
                      pending && 'cursor-not-allowed opacity-40',
                    )}
                  >
                    <SquareDashedMousePointer className="h-4 w-4" />
                  </button>
                  <button
                    type="button"
                    onClick={() => fileInputRef.current?.click()}
                    disabled={!!pending || attachments.length >= MAX_ATTACHMENTS}
                    aria-label={t('attach')}
                    title={t('attach')}
                    className={cn(
                      'grid h-8 w-8 shrink-0 place-items-center rounded-btn text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary',
                      (!!pending || attachments.length >= MAX_ATTACHMENTS) &&
                        'cursor-not-allowed opacity-40',
                    )}
                  >
                    <ImagePlus className="h-4 w-4" />
                  </button>
                  <button
                    type="button"
                    onClick={toggleRecording}
                    disabled={!!pending || transcribing}
                    aria-label={recording ? t('micStop') : t('micStart')}
                    title={recording ? t('micStop') : t('micStart')}
                    className={cn(
                      'grid h-8 w-8 shrink-0 place-items-center rounded-btn transition-colors',
                      recording
                        ? 'bg-error/15 text-error'
                        : 'text-text-muted hover:bg-surface-hover hover:text-text-primary',
                      (!!pending || transcribing) && 'cursor-not-allowed opacity-40',
                    )}
                  >
                    {transcribing ? (
                      <Loader2 className="h-4 w-4 animate-spin" />
                    ) : recording ? (
                      <span className="relative grid place-items-center">
                        <span className="absolute h-7 w-7 animate-ping rounded-full bg-error/30" />
                        <Square className="relative h-3.5 w-3.5 fill-current" />
                      </span>
                    ) : (
                      <Mic className="h-4 w-4" />
                    )}
                  </button>
                  <textarea
                    ref={inputRef}
                    value={input}
                    onChange={(e) => {
                      setInput(e.target.value)
                      requestAnimationFrame(syncTextareaHeight)
                    }}
                    onPaste={(e) => {
                      const files = Array.from(e.clipboardData?.files ?? []).filter((f) =>
                        f.type.startsWith('image/'),
                      )
                      if (files.length) {
                        e.preventDefault()
                        addFiles(files)
                      }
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
                        : recording
                          ? t('micRecording')
                          : t('placeholder')
                    }
                    disabled={!!pending}
                    className="max-h-32 min-h-[24px] flex-1 resize-none bg-transparent text-sm text-text-primary placeholder:text-text-muted focus:outline-none disabled:opacity-50"
                  />
                  <button
                    type="button"
                    onClick={handleSend}
                    disabled={
                      (!input.trim() && !attachments.some((a) => a.status === 'done')) ||
                      loading ||
                      !!pending ||
                      uploading
                    }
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

      {/* Modo feedback: desenhar + apontar + capturar print da página */}
      <FeedbackPicker
        active={feedbackMode}
        onComplete={(draft) => {
          setFeedbackDraft(draft)
          setFeedbackMode(false)
        }}
        onCancel={() => setFeedbackMode(false)}
        labels={{
          title: t('feedbackPicking'),
          drawHint: t('feedbackDrawHint'),
          pointHint: t('feedbackPointHint'),
          modeDraw: t('feedbackModeDraw'),
          modePoint: t('feedbackModePoint'),
          undo: t('feedbackUndo'),
          clear: t('feedbackClear'),
          done: t('feedbackDone'),
          cancel: t('feedbackCancel'),
          esc: t('feedbackEsc'),
          capturing: t('feedbackCapturing'),
          on: t('feedbackOn'),
        }}
      />

      {/* Composer: revê o print + escreve a nota → guarda em /feedback (não vai ao chat) */}
      <FeedbackComposer draft={feedbackDraft} onClose={() => setFeedbackDraft(null)} />
    </>
  )
}
