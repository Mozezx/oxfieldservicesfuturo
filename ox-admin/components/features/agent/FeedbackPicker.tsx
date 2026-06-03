'use client'

import { useCallback, useEffect, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import { AnimatePresence, motion, useMotionValue } from 'framer-motion'
import {
  SquareDashedMousePointer,
  Pencil,
  Undo2,
  Eraser,
  Check,
  GripHorizontal,
} from 'lucide-react'
import {
  accentColor,
  captureFeedback,
  canvasToBlob,
  type CaptureRegion,
} from './feedback-capture'

/** Elemento da interface escolhido pelo utilizador para dar feedback. */
export interface FeedbackTarget {
  element: HTMLElement
  tag: string
  label: string
  selector: string
}

/** Resultado do modo feedback: print composto + desenho + contexto. */
export interface FeedbackDraft {
  screenshot: Blob
  annotation: Blob | null
  target: FeedbackTarget | null
  pageUrl: string
  captureMethod: 'dom' | 'screen'
}

interface Box {
  top: number
  left: number
  width: number
  height: number
}

type Point = { x: number; y: number }

const SKIP = '[data-ox-feedback-ui],[data-ox-agent-panel]'

function boxOf(el: HTMLElement): Box {
  const r = el.getBoundingClientRect()
  return { top: r.top, left: r.left, width: r.width, height: r.height }
}

function describe(el: HTMLElement): { tag: string; label: string } {
  const tag = el.tagName.toLowerCase()
  const raw =
    el.getAttribute('aria-label') ||
    (el as HTMLImageElement).alt ||
    (el as HTMLInputElement).placeholder ||
    el.getAttribute('title') ||
    (el.textContent ?? '').replace(/\s+/g, ' ').trim() ||
    ''
  const label = raw.length > 64 ? `${raw.slice(0, 61)}…` : raw
  return { tag, label }
}

function buildSelector(el: HTMLElement): string {
  const parts: string[] = []
  let node: HTMLElement | null = el
  let depth = 0
  while (node && node.nodeType === 1 && node.tagName.toLowerCase() !== 'body' && depth < 5) {
    let seg = node.tagName.toLowerCase()
    if (node.id) {
      parts.unshift(`${seg}#${node.id}`)
      break
    }
    const parent = node.parentElement
    if (parent) {
      const sameTag = Array.from(parent.children).filter((c) => c.tagName === node!.tagName)
      if (sameTag.length > 1) seg += `:nth-of-type(${sameTag.indexOf(node) + 1})`
    }
    parts.unshift(seg)
    node = node.parentElement
    depth++
  }
  return parts.join(' > ')
}

interface FeedbackPickerProps {
  active: boolean
  onComplete: (draft: FeedbackDraft) => void
  onCancel: () => void
  labels: {
    title: string
    drawHint: string
    pointHint: string
    modeDraw: string
    modePoint: string
    undo: string
    clear: string
    done: string
    cancel: string
    esc: string
    capturing: string
    on: string
  }
}

/**
 * Overlay do modo feedback: desenhar à mão por cima da página (3A) e/ou apontar um
 * elemento específico, depois capturar um print da área (3B, html-to-image com
 * fallback Screen Capture) composto com o desenho num único PNG.
 */
export function FeedbackPicker({ active, onComplete, onCancel, labels }: FeedbackPickerProps) {
  const [mounted, setMounted] = useState(false)
  const [mode, setMode] = useState<'draw' | 'point'>('draw')
  const [hover, setHover] = useState<{ box: Box; tag: string; label: string } | null>(null)
  const [target, setTarget] = useState<FeedbackTarget | null>(null)
  const [strokeCount, setStrokeCount] = useState(0)
  const [capturing, setCapturing] = useState(false)

  const canvasRef = useRef<HTMLCanvasElement>(null)
  const strokesRef = useRef<Point[][]>([])
  const drawingRef = useRef(false)
  const dprRef = useRef(1)

  const dragX = useMotionValue(0)
  const dragY = useMotionValue(0)

  useEffect(() => setMounted(true), [])

  // Reset ao (re)ativar.
  useEffect(() => {
    if (active) {
      setMode('draw')
      setTarget(null)
      setHover(null)
      setCapturing(false)
      strokesRef.current = []
      setStrokeCount(0)
      dragX.set(0)
      dragY.set(0)
    }
  }, [active, dragX, dragY])

  /** (Re)dimensiona o canvas ao viewport e repinta os traços. */
  const sizeCanvas = useCallback(() => {
    const canvas = canvasRef.current
    if (!canvas) return
    const dpr = Math.min(window.devicePixelRatio || 1, 2)
    dprRef.current = dpr
    canvas.width = Math.floor(window.innerWidth * dpr)
    canvas.height = Math.floor(window.innerHeight * dpr)
    canvas.style.width = `${window.innerWidth}px`
    canvas.style.height = `${window.innerHeight}px`
    redraw()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const redraw = useCallback(() => {
    const canvas = canvasRef.current
    if (!canvas) return
    const ctx = canvas.getContext('2d')
    if (!ctx) return
    const dpr = dprRef.current
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
    ctx.clearRect(0, 0, window.innerWidth, window.innerHeight)
    ctx.strokeStyle = accentColor()
    ctx.lineWidth = 3.5
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.shadowColor = 'rgba(0,0,0,0.35)'
    ctx.shadowBlur = 2
    for (const stroke of strokesRef.current) {
      if (stroke.length < 1) continue
      ctx.beginPath()
      ctx.moveTo(stroke[0].x, stroke[0].y)
      for (let i = 1; i < stroke.length; i++) ctx.lineTo(stroke[i].x, stroke[i].y)
      if (stroke.length === 1) ctx.lineTo(stroke[0].x + 0.1, stroke[0].y + 0.1)
      ctx.stroke()
    }
  }, [])

  useEffect(() => {
    if (!active) return
    sizeCanvas()
    const onResize = () => sizeCanvas()
    window.addEventListener('resize', onResize)
    return () => window.removeEventListener('resize', onResize)
  }, [active, sizeCanvas])

  // Modo APONTAR: realce do elemento sob o cursor + clique seleciona.
  const resolve = useCallback((x: number, y: number): HTMLElement | null => {
    const el = document.elementFromPoint(x, y) as HTMLElement | null
    if (!el || el.closest(SKIP)) return null
    return el
  }, [])

  useEffect(() => {
    if (!active || mode !== 'point' || capturing) {
      if (mode !== 'point') setHover(null)
      return
    }
    const prevCursor = document.body.style.cursor
    document.body.style.cursor = 'crosshair'

    const onMove = (e: MouseEvent) => {
      const el = resolve(e.clientX, e.clientY)
      if (!el) return setHover(null)
      setHover({ box: boxOf(el), ...describe(el) })
    }
    const block = (e: Event) => {
      const t = e.target as HTMLElement | null
      if (t?.closest?.(SKIP)) return
      e.preventDefault()
      e.stopPropagation()
    }
    const onClick = (e: MouseEvent) => {
      const t = e.target as HTMLElement | null
      if (t?.closest?.(SKIP)) return
      e.preventDefault()
      e.stopPropagation()
      const el = resolve(e.clientX, e.clientY)
      if (el) {
        setTarget({ element: el, ...describe(el), selector: buildSelector(el) })
        setMode('draw') // volta ao desenho depois de apontar
      }
    }
    window.addEventListener('mousemove', onMove, true)
    window.addEventListener('mousedown', block, true)
    window.addEventListener('pointerdown', block, true)
    window.addEventListener('mouseup', block, true)
    window.addEventListener('click', onClick, true)
    return () => {
      document.body.style.cursor = prevCursor
      window.removeEventListener('mousemove', onMove, true)
      window.removeEventListener('mousedown', block, true)
      window.removeEventListener('pointerdown', block, true)
      window.removeEventListener('mouseup', block, true)
      window.removeEventListener('click', onClick, true)
    }
  }, [active, mode, capturing, resolve])

  // Esc cancela.
  useEffect(() => {
    if (!active) return
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !capturing) {
        e.preventDefault()
        onCancel()
      }
    }
    window.addEventListener('keydown', onKey, true)
    return () => window.removeEventListener('keydown', onKey, true)
  }, [active, capturing, onCancel])

  // Desenho (modo DRAW): pointer events no canvas.
  const onPointerDown = (e: React.PointerEvent<HTMLCanvasElement>) => {
    if (mode !== 'draw' || capturing) return
    e.preventDefault()
    drawingRef.current = true
    canvasRef.current?.setPointerCapture(e.pointerId)
    strokesRef.current.push([{ x: e.clientX, y: e.clientY }])
    setStrokeCount(strokesRef.current.length)
  }
  const onPointerMove = (e: React.PointerEvent<HTMLCanvasElement>) => {
    if (!drawingRef.current || mode !== 'draw') return
    const stroke = strokesRef.current[strokesRef.current.length - 1]
    stroke?.push({ x: e.clientX, y: e.clientY })
    redraw()
  }
  const endStroke = () => {
    drawingRef.current = false
  }

  const undo = () => {
    strokesRef.current.pop()
    setStrokeCount(strokesRef.current.length)
    redraw()
  }
  const clear = () => {
    strokesRef.current = []
    setStrokeCount(0)
    redraw()
  }

  /** Captura o print da área (elemento ou viewport) + desenho e devolve o draft. */
  const done = async () => {
    if (capturing) return
    setCapturing(true)
    // Esconde os realces/cursor antes do print; deixa o browser repintar.
    setHover(null)
    document.body.style.cursor = ''
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))

    let crop: CaptureRegion | null = null
    if (target?.element) {
      const r = target.element.getBoundingClientRect()
      const pad = 12
      const x = Math.max(0, r.left - pad)
      const y = Math.max(0, r.top - pad)
      const width = Math.min(window.innerWidth, r.right + pad) - x
      const height = Math.min(window.innerHeight, r.bottom + pad) - y
      if (width > 8 && height > 8) crop = { x, y, width, height }
    }

    const hasStrokes = strokesRef.current.length > 0
    try {
      const { blob, method } = await captureFeedback(
        hasStrokes ? canvasRef.current : null,
        crop,
      )
      const annotation =
        hasStrokes && canvasRef.current ? await canvasToBlob(canvasRef.current) : null
      onComplete({
        screenshot: blob,
        annotation,
        target,
        pageUrl: window.location.pathname,
        captureMethod: method,
      })
    } catch {
      // Falha na captura → ainda assim deixa registar a nota (sem print).
      onComplete({
        screenshot: null as unknown as Blob,
        annotation: null,
        target,
        pageUrl: window.location.pathname,
        captureMethod: 'dom',
      })
    } finally {
      setCapturing(false)
    }
  }

  if (!mounted) return null

  const labelTop = hover
    ? hover.box.top > 30
      ? hover.box.top - 24
      : hover.box.top + hover.box.height + 6
    : 0

  return createPortal(
    <AnimatePresence>
      {active && (
        <motion.div
          data-ox-feedback-ui
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={{ duration: 0.15 }}
          className="fixed inset-0 z-[210]"
          style={{ visibility: capturing ? 'hidden' : 'visible' }}
        >
          {/* Véu subtil */}
          <div className="pointer-events-none absolute inset-0 bg-slate-950/[0.06]" />

          {/* Canvas de desenho (também é a camada de anotação exportada) */}
          <canvas
            ref={canvasRef}
            onPointerDown={onPointerDown}
            onPointerMove={onPointerMove}
            onPointerUp={endStroke}
            onPointerCancel={endStroke}
            className="absolute inset-0"
            style={{
              cursor: mode === 'draw' ? 'crosshair' : 'default',
              pointerEvents: mode === 'draw' ? 'auto' : 'none',
              touchAction: 'none',
            }}
          />

          {/* Realce do elemento sob o cursor (modo apontar) */}
          {mode === 'point' && hover && (
            <>
              <div
                className="pointer-events-none absolute rounded-[5px] bg-accent/10 ring-2 ring-accent shadow-[0_0_0_3px_rgba(255,255,255,0.35)] transition-all duration-75 ease-out"
                style={{ top: hover.box.top, left: hover.box.left, width: hover.box.width, height: hover.box.height }}
              />
              <div
                className="pointer-events-none absolute max-w-[60vw] truncate rounded-md bg-accent px-2 py-0.5 text-[11px] font-medium text-white shadow-md"
                style={{ top: labelTop, left: Math.max(4, hover.box.left) }}
              >
                <span className="font-mono opacity-80">{hover.tag}</span>
                {hover.label ? <span className="opacity-95"> · {hover.label}</span> : null}
              </div>
            </>
          )}

          {/* Realce persistente do elemento apontado */}
          {target && mode === 'draw' && (
            <div
              className="pointer-events-none absolute rounded-[5px] ring-2 ring-accent/70 ring-offset-1"
              style={{
                top: boxOf(target.element).top,
                left: boxOf(target.element).left,
                width: boxOf(target.element).width,
                height: boxOf(target.element).height,
              }}
            />
          )}

          {/* Barra de ferramentas */}
          <motion.div
            initial={{ y: -12, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ type: 'spring', stiffness: 360, damping: 28 }}
            drag
            dragMomentum={false}
            dragElastic={0}
            style={{ x: dragX, y: dragY }}
            whileDrag={{ scale: 1.02 }}
            className="pointer-events-auto absolute left-1/2 top-5 flex -translate-x-1/2 items-center gap-1.5 rounded-full border border-border bg-content-bg/95 py-1.5 pl-2 pr-1.5 shadow-lg backdrop-blur"
          >
            <span className="flex cursor-grab items-center px-0.5 text-text-muted active:cursor-grabbing">
              <GripHorizontal className="h-3.5 w-3.5" />
            </span>
            {/* Toggle de modo */}
            <div className="flex items-center gap-0.5 rounded-full bg-surface p-0.5">
              <ToolToggle active={mode === 'draw'} onClick={() => setMode('draw')} title={labels.modeDraw}>
                <Pencil className="h-4 w-4" />
              </ToolToggle>
              <ToolToggle active={mode === 'point'} onClick={() => setMode('point')} title={labels.modePoint}>
                <SquareDashedMousePointer className="h-4 w-4" />
              </ToolToggle>
            </div>

            <span className="mx-0.5 hidden text-xs text-text-secondary sm:inline">
              {mode === 'draw' ? labels.drawHint : labels.pointHint}
            </span>

            <div className="mx-0.5 h-5 w-px bg-border" />

            <ToolButton onClick={undo} disabled={strokeCount === 0} title={labels.undo}>
              <Undo2 className="h-4 w-4" />
            </ToolButton>
            <ToolButton onClick={clear} disabled={strokeCount === 0} title={labels.clear}>
              <Eraser className="h-4 w-4" />
            </ToolButton>

            <div className="mx-0.5 h-5 w-px bg-border" />

            <button
              type="button"
              onClick={onCancel}
              className="rounded-full px-3 py-1.5 text-xs font-medium text-text-secondary transition-colors hover:bg-surface-hover hover:text-text-primary"
            >
              {labels.cancel}
            </button>
            <button
              type="button"
              onClick={done}
              className="inline-flex items-center gap-1.5 rounded-full bg-accent px-3.5 py-1.5 text-xs font-semibold text-white shadow-sm transition-colors hover:bg-accent-hover"
            >
              <Check className="h-3.5 w-3.5" />
              {labels.done}
            </button>
          </motion.div>

          {/* Chip do elemento apontado */}
          {target && (
            <div className="pointer-events-none absolute left-1/2 top-[68px] flex -translate-x-1/2 items-center gap-1.5 rounded-full border border-accent/30 bg-accent/10 px-3 py-1 text-[11px] text-accent shadow-sm">
              <SquareDashedMousePointer className="h-3 w-3" />
              <span className="font-mono">{`<${target.tag}>`}</span>
              {target.label ? <span className="opacity-80">· {target.label}</span> : null}
            </div>
          )}
        </motion.div>
      )}
    </AnimatePresence>,
    document.body,
  )
}

function ToolToggle({
  active,
  onClick,
  title,
  children,
}: {
  active: boolean
  onClick: () => void
  title: string
  children: React.ReactNode
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      title={title}
      aria-label={title}
      aria-pressed={active}
      className={
        'grid h-7 w-7 place-items-center rounded-full transition-colors ' +
        (active
          ? 'bg-accent text-white shadow-sm'
          : 'text-text-muted hover:bg-surface-hover hover:text-text-primary')
      }
    >
      {children}
    </button>
  )
}

function ToolButton({
  onClick,
  disabled,
  title,
  children,
}: {
  onClick: () => void
  disabled?: boolean
  title: string
  children: React.ReactNode
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={disabled}
      title={title}
      aria-label={title}
      className="grid h-7 w-7 place-items-center rounded-full text-text-muted transition-colors hover:bg-surface-hover hover:text-text-primary disabled:cursor-not-allowed disabled:opacity-30"
    >
      {children}
    </button>
  )
}
