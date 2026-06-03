'use client'

import { ArrowRight, X } from 'lucide-react'
import { format, parseISO } from 'date-fns'
import type { DispatchProjectWithoutPhases, DispatchWorker } from '@/lib/queries/useDispatch'

interface AssignPhaselessProjectModalProps {
  project: DispatchProjectWithoutPhases
  toWorker: DispatchWorker
  scheduleTimes?: { scheduledStartAt: string; scheduledEndAt: string }
  onConfirm: () => void
  onCancel: () => void
  isPending?: boolean
}

function formatSlot(iso: string): string {
  try {
    return format(parseISO(iso), 'dd/MM · HH:mm')
  } catch {
    return iso
  }
}

export function AssignPhaselessProjectModal({
  project,
  toWorker,
  scheduleTimes,
  onConfirm,
  onCancel,
  isPending,
}: AssignPhaselessProjectModalProps) {
  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm"
      onClick={(e) => {
        if (e.target === e.currentTarget) onCancel()
      }}
    >
      <div className="mx-4 w-full max-w-md overflow-hidden rounded-xl border border-border bg-surface shadow-2xl">
        <div className="flex items-center justify-between border-b border-border px-5 py-4">
          <h2 className="text-sm font-semibold text-text-primary">Confirmar atribuição</h2>
          <button
            type="button"
            onClick={onCancel}
            className="flex h-7 w-7 items-center justify-center rounded-md text-text-secondary hover:bg-surface-hover"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="space-y-4 p-5">
          <div className="space-y-1 rounded-lg bg-surface-hover p-3">
            <p className="text-[11px] font-medium uppercase tracking-wide text-text-secondary">Obra</p>
            <p className="text-sm font-semibold text-text-primary">{project.title}</p>
            <p className="text-xs text-text-secondary">{project.client.name}</p>
          </div>

          <div className="flex items-center gap-3 text-sm">
            <span className="text-text-secondary">Sem responsável</span>
            <ArrowRight className="h-4 w-4 shrink-0 text-text-disabled" />
            <span className="font-medium text-text-primary">{toWorker.user.name}</span>
          </div>

          {scheduleTimes && (
            <p className="text-xs text-text-secondary">
              Horário na timeline:{' '}
              <span className="font-medium text-text-primary">
                {formatSlot(scheduleTimes.scheduledStartAt)} –{' '}
                {formatSlot(scheduleTimes.scheduledEndAt)}
              </span>
            </p>
          )}

          <p className="text-[11px] text-text-disabled">
            Será criada uma fase inicial nesta obra, atribuída ao worker
            {scheduleTimes ? ' com o horário escolhido' : ''}.
          </p>
        </div>

        <div className="flex gap-2 border-t border-border px-5 py-4">
          <button
            type="button"
            onClick={onCancel}
            disabled={isPending}
            className="flex-1 rounded-btn border border-border px-4 py-2 text-sm text-text-secondary transition-colors hover:bg-surface-hover disabled:opacity-50"
          >
            Cancelar
          </button>
          <button
            type="button"
            onClick={onConfirm}
            disabled={isPending}
            className="flex-1 rounded-btn bg-accent px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-accent-hover disabled:opacity-50"
          >
            {isPending ? 'A atribuir…' : 'Confirmar'}
          </button>
        </div>
      </div>
    </div>
  )
}
