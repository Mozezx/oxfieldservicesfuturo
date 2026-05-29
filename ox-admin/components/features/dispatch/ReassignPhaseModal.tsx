'use client'

import { ArrowRight, X } from 'lucide-react'
import type { DispatchPhase, DispatchWorker } from '@/lib/queries/useDispatch'

interface ReassignPhaseModalProps {
  phase: DispatchPhase
  fromWorker: DispatchWorker | null
  toWorker: DispatchWorker | null
  toUnassigned?: boolean
  onConfirm: () => void
  onCancel: () => void
  isPending?: boolean
}

export function ReassignPhaseModal({
  phase,
  fromWorker,
  toWorker,
  toUnassigned,
  onConfirm,
  onCancel,
  isPending,
}: ReassignPhaseModalProps) {
  const fromName = fromWorker?.user.name ?? 'Sem responsável'
  const toName = toUnassigned ? 'Sem responsável' : (toWorker?.user.name ?? '—')

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm"
      onClick={(e) => { if (e.target === e.currentTarget) onCancel() }}
    >
      <div className="bg-surface border border-border rounded-xl shadow-2xl w-full max-w-md mx-4 overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-border">
          <h2 className="text-sm font-semibold text-text-primary">Confirmar reatribuição</h2>
          <button
            onClick={onCancel}
            className="w-7 h-7 flex items-center justify-center rounded-md hover:bg-surface-hover text-text-secondary"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-5 space-y-4">
          <div className="bg-surface-hover rounded-lg p-3 space-y-1">
            <p className="text-[11px] text-text-secondary uppercase tracking-wide font-medium">Fase</p>
            <p className="text-sm font-semibold text-text-primary">{phase.name}</p>
            <p className="text-xs text-text-secondary">{phase.project.title} · {phase.project.client.name}</p>
          </div>

          <div className="flex items-center gap-3">
            <div className="flex-1 bg-surface-hover rounded-lg p-3 text-center">
              <p className="text-[10px] text-text-secondary uppercase tracking-wide mb-1">De</p>
              <p className="text-sm font-medium text-text-primary">{fromName}</p>
            </div>
            <ArrowRight className="w-4 h-4 text-accent shrink-0" />
            <div className="flex-1 bg-accent/10 border border-accent/20 rounded-lg p-3 text-center">
              <p className="text-[10px] text-accent uppercase tracking-wide mb-1">Para</p>
              <p className="text-sm font-semibold text-text-primary">{toName}</p>
            </div>
          </div>
        </div>

        <div className="flex gap-2 px-5 pb-5">
          <button
            onClick={onCancel}
            disabled={isPending}
            className="flex-1 px-4 py-2 text-sm rounded-btn border border-border text-text-secondary hover:bg-surface-hover transition-colors disabled:opacity-50"
          >
            Cancelar
          </button>
          <button
            onClick={onConfirm}
            disabled={isPending}
            className="flex-1 px-4 py-2 text-sm rounded-btn bg-accent text-white font-medium hover:bg-accent-hover transition-colors disabled:opacity-50"
          >
            {isPending ? 'Salvando…' : 'Confirmar'}
          </button>
        </div>
      </div>
    </div>
  )
}
