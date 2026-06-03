'use client'

import { useMemo, useState } from 'react'
import { X } from 'lucide-react'
import { toast } from 'sonner'
import { cn } from '@/lib/utils/cn'
import {
  useAssignCrewToPhase,
  useUpdatePhaseDetails,
  useUpdatePhaseStatus,
  type DispatchPhase,
  type DispatchWorker,
  type DispatchCrew,
} from '@/lib/queries/useDispatch'

interface PhaseDetailModalProps {
  phase: DispatchPhase
  workers: DispatchWorker[]
  crews?: DispatchCrew[]
  onClose: () => void
}

type PhaseStatus = DispatchPhase['status']

const STATUS_META: Record<PhaseStatus, { label: string; dot: string }> = {
  pending: { label: 'Pendente', dot: 'bg-amber-400' },
  in_progress: { label: 'Em andamento', dot: 'bg-sky-400' },
  under_review: { label: 'Em revisão', dot: 'bg-indigo-400' },
  completed: { label: 'Concluída', dot: 'bg-emerald-400' },
}

// Mirrors the backend state machine (phases.service.isValidPhaseTransition).
const STATUS_TRANSITIONS: Record<PhaseStatus, PhaseStatus[]> = {
  pending: ['in_progress'],
  in_progress: ['under_review'],
  under_review: ['completed', 'in_progress'],
  completed: [],
}

function extractError(err: unknown): string | undefined {
  const msg = (err as { response?: { data?: { message?: unknown } } })?.response?.data?.message
  if (Array.isArray(msg)) return msg.join(', ')
  if (typeof msg === 'string') return msg
  return undefined
}

export function PhaseDetailModal({ phase, workers, crews = [], onClose }: PhaseDetailModalProps) {
  const updateDetails = useUpdatePhaseDetails()
  const updateStatus = useUpdatePhaseStatus()
  const assignCrew = useAssignCrewToPhase()

  const initialDate = phase.scheduledStartAt ? phase.scheduledStartAt.slice(0, 10) : ''
  const initialStart = phase.scheduledStartAt ? phase.scheduledStartAt.slice(11, 16) : ''
  const initialEnd = phase.scheduledEndAt ? phase.scheduledEndAt.slice(11, 16) : ''

  const [name, setName] = useState(phase.name)
  const [status, setStatus] = useState<PhaseStatus>(phase.status)
  const [workerId, setWorkerId] = useState(phase.assignedWorkerId ?? '')
  const [assignMode, setAssignMode] = useState<'worker' | 'crew'>(phase.crewId ? 'crew' : 'worker')
  const [crewId, setCrewId] = useState(phase.crewId ?? '')
  const [date, setDate] = useState(initialDate)
  const [startTime, setStartTime] = useState(initialStart)
  const [endTime, setEndTime] = useState(initialEnd)

  const allowedStatuses = useMemo<PhaseStatus[]>(
    () => [phase.status, ...STATUS_TRANSITIONS[phase.status]],
    [phase.status],
  )

  const trimmedName = name.trim()
  const isPending = updateDetails.isPending || updateStatus.isPending || assignCrew.isPending

  function buildScheduleIso(time: string): string | null {
    if (!date || !time) return null
    const [y, m, d] = date.split('-').map(Number)
    const [h, min] = time.split(':').map(Number)
    return new Date(y, m - 1, d, h, min, 0, 0).toISOString()
  }

  async function handleSave() {
    if (!trimmedName) {
      toast.error('O nome da fase não pode ficar vazio')
      return
    }

    const statusChanged = status !== phase.status
    const nameChanged = trimmedName !== phase.name
    const scheduleTouched =
      date !== initialDate || startTime !== initialStart || endTime !== initialEnd

    try {
      // ── Atribuir a uma EQUIPE ──────────────────────────────────────────────
      if (assignMode === 'crew') {
        if (!crewId) {
          toast.error('Selecione uma equipe')
          return
        }
        if (nameChanged) {
          await updateDetails.mutateAsync({
            projectId: phase.projectId,
            phaseId: phase.id,
            changes: { name: trimmedName },
          })
        }
        await assignCrew.mutateAsync({
          projectId: phase.projectId,
          phaseId: phase.id,
          crewId,
          scheduledStartAt: buildScheduleIso(startTime),
          scheduledEndAt: buildScheduleIso(endTime),
        })
        if (statusChanged) {
          await updateStatus.mutateAsync({ phaseId: phase.id, status })
        }
        toast.success('Fase atribuída à equipe')
        onClose()
        return
      }

      // ── Atribuição individual (worker) ─────────────────────────────────────
      const changes: {
        name?: string
        assignedWorkerId?: string | null
        scheduledStartAt?: string | null
        scheduledEndAt?: string | null
      } = {}

      if (nameChanged) changes.name = trimmedName
      if (workerId !== (phase.assignedWorkerId ?? '')) changes.assignedWorkerId = workerId || null
      if (scheduleTouched) {
        changes.scheduledStartAt = buildScheduleIso(startTime)
        changes.scheduledEndAt = buildScheduleIso(endTime)
      }

      const hasDetailChanges = Object.keys(changes).length > 0
      if (!hasDetailChanges && !statusChanged) {
        onClose()
        return
      }
      if (hasDetailChanges) {
        await updateDetails.mutateAsync({ projectId: phase.projectId, phaseId: phase.id, changes })
      }
      if (statusChanged) {
        await updateStatus.mutateAsync({ phaseId: phase.id, status })
      }
      toast.success('Fase atualizada')
      onClose()
    } catch (err) {
      toast.error(extractError(err) ?? 'Erro ao salvar a fase')
    }
  }

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm"
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose()
      }}
    >
      <div className="mx-4 w-full max-w-lg overflow-hidden rounded-xl border border-border bg-surface shadow-2xl">
        {/* Header */}
        <div className="flex items-start justify-between gap-3 border-b border-border px-5 py-4">
          <div className="min-w-0">
            <p className="text-[11px] font-medium uppercase tracking-wide text-text-secondary">
              Fase {phase.order} · {phase.project.client.name}
            </p>
            <h2 className="truncate text-sm font-semibold text-text-primary">Editar fase</h2>
          </div>
          <button
            onClick={onClose}
            className="flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-text-secondary hover:bg-surface-hover"
            aria-label="Fechar"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        {/* Body */}
        <div className="max-h-[70vh] space-y-4 overflow-y-auto p-5">
          {/* Name */}
          <div>
            <label className="mb-1 block text-xs font-medium text-text-secondary">Nome da fase</label>
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className="w-full rounded-input border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
              placeholder="Nome da fase"
            />
          </div>

          {/* Status — only valid transitions are offered */}
          <div>
            <label className="mb-1.5 block text-xs font-medium text-text-secondary">Status</label>
            <div className="flex flex-wrap gap-1.5">
              {allowedStatuses.map((s) => {
                const meta = STATUS_META[s]
                const active = status === s
                return (
                  <button
                    key={s}
                    type="button"
                    onClick={() => setStatus(s)}
                    className={`flex items-center gap-1.5 rounded-btn border px-2.5 py-1.5 text-xs font-medium transition-colors ${
                      active
                        ? 'border-accent bg-accent/10 text-accent'
                        : 'border-border text-text-secondary hover:bg-surface-hover'
                    }`}
                  >
                    <span className={`h-1.5 w-1.5 rounded-full ${meta.dot}`} />
                    {meta.label}
                  </button>
                )
              })}
            </div>
            {phase.status === 'completed' && (
              <p className="mt-1.5 text-[11px] text-text-disabled">
                Fases concluídas não podem mudar de status.
              </p>
            )}
          </div>

          {/* Responsável — worker individual ou equipe inteira */}
          <div>
            <label className="mb-1.5 block text-xs font-medium text-text-secondary">Responsável</label>
            <div className="mb-2 inline-flex rounded-btn border border-border p-0.5">
              {(['worker', 'crew'] as const).map((mode) => (
                <button
                  key={mode}
                  type="button"
                  onClick={() => setAssignMode(mode)}
                  className={cn(
                    'rounded px-3 py-1 text-xs font-medium transition-colors',
                    assignMode === mode
                      ? 'bg-accent/10 text-accent'
                      : 'text-text-secondary hover:text-text-primary',
                  )}
                >
                  {mode === 'worker' ? 'Worker' : 'Equipe'}
                </button>
              ))}
            </div>

            {assignMode === 'worker' ? (
              <select
                value={workerId}
                onChange={(e) => setWorkerId(e.target.value)}
                className="w-full rounded-input border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
              >
                <option value="">Sem responsável</option>
                {workers.map((w) => (
                  <option key={w.id} value={w.id}>
                    {w.user.name}
                  </option>
                ))}
              </select>
            ) : (
              <>
                <select
                  value={crewId}
                  onChange={(e) => setCrewId(e.target.value)}
                  disabled={crews.length === 0}
                  className="w-full rounded-input border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent disabled:opacity-50"
                >
                  <option value="">Selecione uma equipe…</option>
                  {crews.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.name} ({c.members.length} {c.members.length === 1 ? 'membro' : 'membros'})
                    </option>
                  ))}
                </select>
                <p className="mt-1 text-[11px] text-text-disabled">
                  {crews.length === 0
                    ? 'Nenhuma equipe cadastrada.'
                    : 'A fase vai para todos os membros; o 1º vira líder.'}
                </p>
              </>
            )}
          </div>

          {/* Schedule */}
          <div>
            <label className="mb-1 block text-xs font-medium text-text-secondary">Agendamento</label>
            <div className="grid grid-cols-3 gap-2">
              <input
                type="date"
                value={date}
                onChange={(e) => setDate(e.target.value)}
                className="rounded-input border border-border bg-surface-hover px-2 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
                aria-label="Data"
              />
              <input
                type="time"
                value={startTime}
                onChange={(e) => setStartTime(e.target.value)}
                disabled={!date}
                className="rounded-input border border-border bg-surface-hover px-2 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent disabled:opacity-50"
                aria-label="Início"
              />
              <input
                type="time"
                value={endTime}
                onChange={(e) => setEndTime(e.target.value)}
                disabled={!date}
                className="rounded-input border border-border bg-surface-hover px-2 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent disabled:opacity-50"
                aria-label="Fim"
              />
            </div>
            {date && (
              <button
                type="button"
                onClick={() => {
                  setDate('')
                  setStartTime('')
                  setEndTime('')
                }}
                className="mt-1.5 text-[11px] text-text-disabled hover:text-error"
              >
                Remover horário
              </button>
            )}
          </div>

        </div>

        {/* Footer */}
        <div className="flex gap-2 border-t border-border px-5 py-4">
          <button
            onClick={onClose}
            disabled={isPending}
            className="flex-1 rounded-btn border border-border px-4 py-2 text-sm text-text-secondary transition-colors hover:bg-surface-hover disabled:opacity-50"
          >
            Cancelar
          </button>
          <button
            onClick={handleSave}
            disabled={isPending || !trimmedName}
            className="flex-1 rounded-btn bg-accent px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-accent-hover disabled:opacity-50"
          >
            {isPending ? 'Salvando…' : 'Salvar'}
          </button>
        </div>
      </div>
    </div>
  )
}
