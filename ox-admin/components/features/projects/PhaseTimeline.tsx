'use client'

import { useState, useRef } from 'react'
import { useTranslations } from 'next-intl'
import { Play, X, RotateCcw, AlertTriangle } from 'lucide-react'
import { motion, AnimatePresence } from 'framer-motion'
import { Badge } from '@/components/ui/Badge'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import api from '@/lib/api'
import type { Phase } from '@/lib/queries/useProjects'

interface PhaseTimelineProps {
  phases: Phase[]
  onReworkRequested?: () => void
}

function isVideoEvidence(type: string | undefined) {
  return (type ?? '').toLowerCase().startsWith('video/')
}

const REWORKABLE_STATUSES = ['rejected']

export function PhaseTimeline({ phases, onReworkRequested }: PhaseTimelineProps) {
  const t = useTranslations('phaseTimeline')
  const sorted = [...phases].sort((a, b) => a.order - b.order)
  const [lightbox, setLightbox] = useState<{ url: string; type: string } | null>(null)
  const [reworkPhase, setReworkPhase] = useState<Phase | null>(null)
  const [reworkReason, setReworkReason] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [reworkError, setReworkError] = useState<string | null>(null)
  const textareaRef = useRef<HTMLTextAreaElement>(null)

  async function handleReworkSubmit() {
    if (!reworkPhase) return
    setSubmitting(true)
    setReworkError(null)
    try {
      await api.post(`/phases/${reworkPhase.id}/validate`, {
        approved: false,
        reason: reworkReason.trim() || undefined,
      })
      setReworkPhase(null)
      setReworkReason('')
      onReworkRequested?.()
    } catch (err: any) {
      setReworkError(err?.response?.data?.message ?? 'Erro ao solicitar retrabalho')
    } finally {
      setSubmitting(false)
    }
  }

  function openReworkDialog(phase: Phase) {
    setReworkPhase(phase)
    setReworkReason('')
    setReworkError(null)
    setTimeout(() => textareaRef.current?.focus(), 50)
  }

  function closeReworkDialog() {
    if (submitting) return
    setReworkPhase(null)
    setReworkReason('')
    setReworkError(null)
  }

  return (
    <>
      <div className="overflow-x-auto pb-2">
        <div className="flex items-stretch gap-3 min-w-max">
        {sorted.map((phase, i) => (
          <div key={phase.id} className="flex items-center gap-3">
            <div className="w-[260px] rounded-lg border border-divider bg-surface/40 p-4">
              <div className="flex items-center justify-between mb-3">
                <div className="w-8 h-8 rounded-full bg-surface2 border border-divider flex items-center justify-center text-xs text-text-secondary font-medium">
                  {i + 1}
                </div>
                <Badge status={phase.status} />
              </div>
              <div className="flex items-start justify-between gap-3">
                <span className="text-white font-medium text-sm leading-snug">{phase.name}</span>
                <span className="text-text-secondary text-sm whitespace-nowrap">{formatCurrency(Number(phase.amount))}</span>
              </div>

              {phase.status === 'rejected' && phase.reworkReason && (
                <div className="mt-3 flex items-start gap-2 rounded-md bg-amber-500/10 border border-amber-500/30 px-3 py-2">
                  <AlertTriangle className="w-3.5 h-3.5 text-amber-400 mt-0.5 shrink-0" />
                  <p className="text-xs text-amber-300 leading-snug">{phase.reworkReason}</p>
                </div>
              )}

              {phase.evidences && phase.evidences.length > 0 && (
                <div className="mt-2 flex gap-2 flex-wrap">
                  {phase.evidences.map((ev) => (
                    <button
                      key={ev.id}
                      type="button"
                      onClick={() => setLightbox({ url: ev.url, type: ev.type })}
                      className="relative w-16 h-16 rounded overflow-hidden border border-divider hover:border-accent transition-colors focus:outline-none focus:ring-2 focus:ring-accent bg-surface2"
                    >
                      {isVideoEvidence(ev.type) ? (
                        <>
                          <video
                            src={ev.url}
                            muted
                            playsInline
                            preload="metadata"
                            className="absolute inset-0 w-full h-full object-cover opacity-70 pointer-events-none"
                          />
                          <span className="absolute inset-0 flex items-center justify-center text-white/90">
                            <Play className="w-7 h-7 drop-shadow-md" aria-hidden />
                          </span>
                        </>
                      ) : (
                        <img
                          src={ev.url}
                          alt={t('evidenceAlt')}
                          className="w-full h-full object-cover"
                        />
                      )}
                    </button>
                  ))}
                </div>
              )}

              {REWORKABLE_STATUSES.includes(phase.status) && (
                <button
                  type="button"
                  onClick={() => openReworkDialog(phase)}
                  className="mt-3 w-full flex items-center justify-center gap-1.5 rounded-md border border-amber-500/40 bg-amber-500/10 px-3 py-1.5 text-xs font-medium text-amber-400 hover:bg-amber-500/20 transition-colors"
                >
                  <RotateCcw className="w-3 h-3" />
                  Solicitar retrabalho
                </button>
              )}
            </div>
            {i < sorted.length - 1 && <div className="h-px w-6 bg-divider" />}
          </div>
        ))}
        </div>
      </div>

      {/* Lightbox */}
      <AnimatePresence>
        {lightbox && (
          <motion.div
            className="fixed inset-0 bg-black/90 z-50 flex items-center justify-center"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={() => setLightbox(null)}
          >
            <button
              type="button"
              className="absolute top-4 right-4 text-white/70 hover:text-white transition-colors"
              onClick={() => setLightbox(null)}
            >
              <X className="w-7 h-7" />
            </button>
            {isVideoEvidence(lightbox.type) ? (
              <video
                src={lightbox.url}
                controls
                playsInline
                className="max-w-[90vw] max-h-[90vh] rounded-lg"
                onClick={(e) => e.stopPropagation()}
              />
            ) : (
              <motion.img
                src={lightbox.url}
                alt={t('evidenceExpandedAlt')}
                className="max-w-[90vw] max-h-[90vh] object-contain rounded-lg"
                initial={{ scale: 0.9, opacity: 0 }}
                animate={{ scale: 1, opacity: 1 }}
                exit={{ scale: 0.9, opacity: 0 }}
                onClick={(e) => e.stopPropagation()}
              />
            )}
          </motion.div>
        )}
      </AnimatePresence>

      {/* Rework dialog */}
      <AnimatePresence>
        {reworkPhase && (
          <motion.div
            className="fixed inset-0 bg-black/70 z-50 flex items-center justify-center p-4"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={closeReworkDialog}
          >
            <motion.div
              className="w-full max-w-md rounded-xl bg-surface border border-divider p-6 shadow-xl"
              initial={{ scale: 0.95, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ scale: 0.95, opacity: 0 }}
              onClick={(e) => e.stopPropagation()}
            >
              <div className="flex items-start justify-between mb-4">
                <div>
                  <h2 className="text-white font-semibold text-base">Solicitar retrabalho</h2>
                  <p className="text-text-secondary text-sm mt-0.5">Fase {reworkPhase.order} — {reworkPhase.name}</p>
                </div>
                <button
                  type="button"
                  onClick={closeReworkDialog}
                  disabled={submitting}
                  className="text-text-secondary hover:text-white transition-colors"
                >
                  <X className="w-5 h-5" />
                </button>
              </div>

              <label className="block text-xs font-medium text-text-secondary mb-1.5 uppercase tracking-wide">
                Motivo (opcional)
              </label>
              <textarea
                ref={textareaRef}
                value={reworkReason}
                onChange={(e) => setReworkReason(e.target.value)}
                maxLength={500}
                rows={4}
                placeholder="Descreva o que precisa ser corrigido ou refeito pelo trabalhador..."
                className="w-full rounded-lg border border-divider bg-surface2 px-3 py-2 text-sm text-white placeholder:text-text-secondary/50 focus:outline-none focus:ring-2 focus:ring-amber-500/50 resize-none"
              />
              <p className="text-right text-xs text-text-secondary mt-1">{reworkReason.length}/500</p>

              {reworkError && (
                <p className="mt-2 text-xs text-red-400">{reworkError}</p>
              )}

              <div className="flex gap-3 mt-5">
                <button
                  type="button"
                  onClick={closeReworkDialog}
                  disabled={submitting}
                  className="flex-1 rounded-lg border border-divider px-4 py-2 text-sm text-text-secondary hover:text-white transition-colors disabled:opacity-50"
                >
                  Cancelar
                </button>
                <button
                  type="button"
                  onClick={handleReworkSubmit}
                  disabled={submitting}
                  className="flex-1 rounded-lg bg-amber-500 px-4 py-2 text-sm font-semibold text-black hover:bg-amber-400 transition-colors disabled:opacity-50 flex items-center justify-center gap-2"
                >
                  {submitting ? (
                    <span className="w-4 h-4 border-2 border-black/30 border-t-black rounded-full animate-spin" />
                  ) : (
                    <RotateCcw className="w-4 h-4" />
                  )}
                  Solicitar retrabalho
                </button>
              </div>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </>
  )
}
