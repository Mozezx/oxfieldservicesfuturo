'use client'

import { useCallback, useEffect, useState } from 'react'
import { createPortal } from 'react-dom'
import { AnimatePresence, motion } from 'framer-motion'
import { SquareDashedMousePointer } from 'lucide-react'

/** Elemento da interface escolhido pelo utilizador para dar feedback. */
export interface FeedbackTarget {
  /** Referência viva ao nó do DOM (usada apenas no cliente). */
  element: HTMLElement
  tag: string
  label: string
  selector: string
}

interface Box {
  top: number
  left: number
  width: number
  height: number
}

/** Elementos que o seletor nunca deve apanhar (o próprio chat e a UI do picker). */
const SKIP = '[data-ox-feedback-ui],[data-ox-agent-panel]'

function boxOf(el: HTMLElement): Box {
  const r = el.getBoundingClientRect()
  return { top: r.top, left: r.left, width: r.width, height: r.height }
}

/** Nome amigável + tag para um elemento qualquer. */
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

/** Caminho CSS curto e legível até ao elemento (pára no primeiro id). */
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
  onPick: (target: FeedbackTarget) => void
  onCancel: () => void
  labels: { picking: string; esc: string; cancel: string }
}

/**
 * Overlay de "modo feedback": com o cursor em cruz, realça o elemento sob o
 * ponteiro e captura o clique (sem disparar a ação real do elemento) para
 * devolver os seus metadados ao chat.
 */
export function FeedbackPicker({ active, onPick, onCancel, labels }: FeedbackPickerProps) {
  const [mounted, setMounted] = useState(false)
  const [hover, setHover] = useState<{ box: Box; tag: string; label: string } | null>(null)

  useEffect(() => setMounted(true), [])

  const resolve = useCallback((x: number, y: number): HTMLElement | null => {
    const el = document.elementFromPoint(x, y) as HTMLElement | null
    if (!el || el.closest(SKIP)) return null
    return el
  }, [])

  useEffect(() => {
    if (!active) {
      setHover(null)
      return
    }

    const prevCursor = document.body.style.cursor
    const prevSelect = document.body.style.userSelect
    document.body.style.cursor = 'crosshair'
    document.body.style.userSelect = 'none'

    const onMove = (e: MouseEvent) => {
      const el = resolve(e.clientX, e.clientY)
      if (!el) {
        setHover(null)
        return
      }
      setHover({ box: boxOf(el), ...describe(el) })
    }

    // Bloqueia ações reais (navegação, drag, foco) enquanto se escolhe.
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
      if (el) onPick({ element: el, ...describe(el), selector: buildSelector(el) })
    }

    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault()
        onCancel()
      }
    }

    window.addEventListener('mousemove', onMove, true)
    window.addEventListener('mousedown', block, true)
    window.addEventListener('pointerdown', block, true)
    window.addEventListener('mouseup', block, true)
    window.addEventListener('click', onClick, true)
    window.addEventListener('keydown', onKey, true)

    return () => {
      document.body.style.cursor = prevCursor
      document.body.style.userSelect = prevSelect
      window.removeEventListener('mousemove', onMove, true)
      window.removeEventListener('mousedown', block, true)
      window.removeEventListener('pointerdown', block, true)
      window.removeEventListener('mouseup', block, true)
      window.removeEventListener('click', onClick, true)
      window.removeEventListener('keydown', onKey, true)
    }
  }, [active, resolve, onPick, onCancel])

  if (!mounted) return null

  // Etiqueta acima do elemento; cai para baixo quando não há espaço no topo.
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
          className="pointer-events-none fixed inset-0 z-[60]"
        >
          {/* Véu subtil para sinalizar o modo ativo */}
          <div className="absolute inset-0 bg-slate-950/[0.06]" />

          {/* Realce do elemento sob o cursor */}
          {hover && (
            <>
              <div
                className="absolute rounded-[5px] bg-accent/10 ring-2 ring-accent shadow-[0_0_0_3px_rgba(255,255,255,0.35)] transition-all duration-75 ease-out"
                style={{
                  top: hover.box.top,
                  left: hover.box.left,
                  width: hover.box.width,
                  height: hover.box.height,
                }}
              />
              <div
                className="absolute max-w-[60vw] truncate rounded-md bg-accent px-2 py-0.5 text-[11px] font-medium text-white shadow-md transition-all duration-75 ease-out"
                style={{ top: labelTop, left: Math.max(4, hover.box.left) }}
              >
                <span className="font-mono opacity-80">{hover.tag}</span>
                {hover.label ? <span className="opacity-95"> · {hover.label}</span> : null}
              </div>
            </>
          )}

          {/* Pílula de instrução */}
          <motion.div
            initial={{ y: -12, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ type: 'spring', stiffness: 360, damping: 28 }}
            className="pointer-events-auto absolute left-1/2 top-6 flex -translate-x-1/2 items-center gap-3 rounded-full border border-border bg-content-bg/95 py-2 pl-4 pr-2 shadow-lg backdrop-blur"
          >
            <SquareDashedMousePointer className="h-4 w-4 shrink-0 text-accent" />
            <span className="text-sm font-medium text-text-primary">{labels.picking}</span>
            <kbd className="hidden rounded border border-border bg-surface px-1.5 py-0.5 font-mono text-[10px] text-text-muted sm:inline">
              {labels.esc}
            </kbd>
            <button
              type="button"
              onClick={onCancel}
              className="rounded-full bg-surface px-3 py-1 text-xs font-medium text-text-secondary transition-colors hover:bg-surface-hover hover:text-text-primary"
            >
              {labels.cancel}
            </button>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>,
    document.body,
  )
}
