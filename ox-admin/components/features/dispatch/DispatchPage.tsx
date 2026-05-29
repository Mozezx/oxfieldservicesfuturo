'use client'

import { useState, useCallback, useMemo, useEffect } from 'react'
import { format } from 'date-fns'
import {
  DndContext,
  DragOverlay,
  PointerSensor,
  useSensor,
  useSensors,
  type DragEndEvent,
  type DragStartEvent,
} from '@dnd-kit/core'
import { AlertCircle, ArrowRight, Search, Users } from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { Link } from '@/i18n/navigation'
import { toast } from 'sonner'
import { cn } from '@/lib/utils/cn'
import {
  DEFAULT_ROW_HEIGHT,
  DEFAULT_SNAP_MINUTES,
  phaseDurationMs,
  pctToScheduleTimes,
  pointerPctInRow,
  type SnapMinutes,
} from '@/lib/dispatch/timeline-math'

import {
  useDispatch,
  useReassignPhase,
  useReschedulePhase,
  useAssignProjectToWorker,
  type DispatchPhase,
  type DispatchProjectWithoutPhases,
  type DispatchWorker,
  type DispatchQuery,
} from '@/lib/queries/useDispatch'

import { DispatchToolbar, type DispatchView } from './DispatchToolbar'
import { WorkersSidebar } from './WorkersSidebar'
import { WorkerRow, TimelineHourAxis } from './WorkerRow'
import { UnassignedPhasesPanel } from './UnassignedPhasesPanel'
import { PhaseCard } from './PhaseCard'
import { ReassignPhaseModal } from './ReassignPhaseModal'

interface ScheduleModalState {
  phase: DispatchPhase
}

interface PendingDrop {
  phase: DispatchPhase
  fromWorker: DispatchWorker | null
  toWorker: DispatchWorker | null
  toUnassigned: boolean
  scheduleTimes?: { scheduledStartAt: string; scheduledEndAt: string }
}

const ROW_HEIGHT_STORAGE_KEY = 'ox-admin-dispatch-row-height'
const SNAP_MINUTES_STORAGE_KEY = 'ox-admin-dispatch-snap-minutes'

function resolveTimelineDropPct(event: DragEndEvent): number | null {
  const over = event.over
  if (!over?.data.current || over.data.current.type !== 'worker-row') return null
  const workerId = over.data.current.workerId as string
  const rowEl = document.getElementById(`timeline-row-${workerId}`)
  const translated = event.active.rect.current.translated
  if (!rowEl || !translated) return null
  const rowRect = rowEl.getBoundingClientRect()
  if (rowRect.width <= 0) return null
  const centerX = translated.left + translated.width / 2
  return pointerPctInRow(centerX, rowRect)
}

const ASSIGNABLE_PROJECT_STATUSES = new Set([
  'matched', 'contract_signed', 'active_escrow', 'in_execution', 'closing',
])
const LOCKED_PHASE_STATUSES = new Set(['completed'])

export function DispatchPage() {
  const [date, setDate] = useState(() => format(new Date(), 'yyyy-MM-dd'))
  const [view, setView] = useState<DispatchView>('day')
  const [includeCompleted, setIncludeCompleted] = useState(false)
  const [skillFilter, setSkillFilter] = useState('')
  const [selectedWorkerId, setSelectedWorkerId] = useState<string | null>(null)
  const [workerSearch, setWorkerSearch] = useState('')
  const [rowHeight, setRowHeight] = useState(DEFAULT_ROW_HEIGHT)
  const [rowHeightHydrated, setRowHeightHydrated] = useState(false)
  const [snapMinutes, setSnapMinutes] = useState<SnapMinutes>(DEFAULT_SNAP_MINUTES)

  const [activeDrag, setActiveDrag] = useState<DispatchPhase | null>(null)
  const [activeDragProject, setActiveDragProject] = useState<DispatchProjectWithoutPhases | null>(null)
  const [pendingDrop, setPendingDrop] = useState<PendingDrop | null>(null)
  const [scheduleModal, setScheduleModal] = useState<ScheduleModalState | null>(null)

  const query: DispatchQuery = useMemo(() => ({
    date,
    view,
    includeCompleted,
    skills: skillFilter || undefined,
  }), [date, view, includeCompleted, skillFilter])

  const { data: board, isLoading, refetch, isError } = useDispatch(query)
  const reassign = useReassignPhase(query)
  const reschedule = useReschedulePhase(query)
  const assignProject = useAssignProjectToWorker()

  const sensors = useSensors(
    useSensor(PointerSensor, { activationConstraint: { distance: 8 } }),
  )

  useEffect(() => {
    setRowHeightHydrated(true)
    try {
      const stored = localStorage.getItem(ROW_HEIGHT_STORAGE_KEY)
      if (stored) setRowHeight(Number(stored))
      const storedSnap = localStorage.getItem(SNAP_MINUTES_STORAGE_KEY)
      if (storedSnap) setSnapMinutes(Number(storedSnap) as SnapMinutes)
    } catch {
      /* ignore */
    }
  }, [])

  function handleRowHeightChange(height: number) {
    setRowHeight(height)
    try {
      localStorage.setItem(ROW_HEIGHT_STORAGE_KEY, String(height))
    } catch {
      /* ignore */
    }
  }

  function handleSnapMinutesChange(snap: SnapMinutes) {
    setSnapMinutes(snap)
    try {
      localStorage.setItem(SNAP_MINUTES_STORAGE_KEY, String(snap))
    } catch {
      /* ignore */
    }
  }

  // Collect all available skills across workers
  const availableSkills = useMemo(() => {
    if (!board) return []
    const set = new Set<string>()
    board.workers.forEach((w) => w.skills.forEach((s) => set.add(s)))
    return Array.from(set).sort()
  }, [board])

  const handleDragStart = useCallback((event: DragStartEvent) => {
    const dragType = event.active.data.current?.type as string | undefined
    if (dragType === 'phaseless-project') {
      setActiveDragProject(event.active.data.current?.project as DispatchProjectWithoutPhases)
      return
    }
    const phase = event.active.data.current?.phase as DispatchPhase | undefined
    if (phase) setActiveDrag(phase)
  }, [])

  const handleDragEnd = useCallback(
    (event: DragEndEvent) => {
      setActiveDrag(null)
      setActiveDragProject(null)
      const { active, over } = event
      if (!over || !board) return

      // Handle phaseless project drag → assign to worker
      const dragType = active.data.current?.type as string | undefined
      if (dragType === 'phaseless-project') {
        const project = active.data.current?.project as DispatchProjectWithoutPhases | undefined
        if (!project) return
        const overData = over.data.current as { workerId?: string; type?: string } | undefined
        if (overData?.type === 'worker-row' && overData.workerId) {
          const toWorker = board.workers.find((w) => w.id === overData.workerId) ?? null
          assignProject.mutate(
            { projectId: project.id, workerId: overData.workerId },
            {
              onSuccess: () =>
                toast.success(`${project.title} atribuído a ${toWorker?.user.name ?? 'worker'}`),
              onError: () => toast.error('Erro ao atribuir projeto'),
            },
          )
        }
        return
      }

      const phase = active.data.current?.phase as DispatchPhase | undefined
      if (!phase) return

      // Block locked phases
      if (LOCKED_PHASE_STATUSES.has(phase.status)) return
      if (!ASSIGNABLE_PROJECT_STATUSES.has(phase.project.status)) return

      const overId = String(over.id)
      const overData = over.data.current as { workerId?: string; type?: string } | undefined
      const overType = overData?.type

      const targetWorkerId = overType === 'worker-row' ? overData?.workerId ?? null : null
      const targetUnassigned = overId === 'unassigned' || overType === 'unassigned'
      const timelinePct = view === 'day' ? resolveTimelineDropPct(event) : null

      if (targetWorkerId && timelinePct !== null) {
        const durationMs = phaseDurationMs(phase)
        const times = pctToScheduleTimes(timelinePct, date, durationMs, snapMinutes)
        const toWorker = board.workers.find((w) => w.id === targetWorkerId) ?? null

        if (targetWorkerId === phase.assignedWorkerId) {
          const prevKey = phase.scheduledStartAt?.slice(0, 16) ?? ''
          const nextKey = times.scheduledStartAt.slice(0, 16)
          if (prevKey === nextKey) return

          reschedule.mutate(
            { projectId: phase.projectId, phaseId: phase.id, ...times },
            {
              onSuccess: () => toast.success('Horário atualizado'),
              onError: () => toast.error('Erro ao atualizar horário'),
            },
          )
          return
        }

        const fromWorker = board.workers.find((w) => w.id === phase.assignedWorkerId) ?? null
        if (fromWorker && toWorker && fromWorker.id !== toWorker.id) {
          setPendingDrop({ phase, fromWorker, toWorker, toUnassigned: false, scheduleTimes: times })
          return
        }

        reassign.mutate(
          {
            projectId: phase.projectId,
            phaseId: phase.id,
            assignedWorkerId: targetWorkerId,
            scheduledStartAt: times.scheduledStartAt,
            scheduledEndAt: times.scheduledEndAt,
          },
          {
            onSuccess: () => toast.success(`Fase agendada para ${toWorker?.user.name ?? 'worker'}`),
            onError: () => toast.error('Erro ao agendar fase'),
          },
        )
        return
      }

      // Nothing changed on same row without timeline position
      if (!targetUnassigned && targetWorkerId === phase.assignedWorkerId) return
      if (targetUnassigned && phase.assignedWorkerId === null) return

      const fromWorker = board.workers.find((w) => w.id === phase.assignedWorkerId) ?? null
      const toWorker = targetWorkerId ? board.workers.find((w) => w.id === targetWorkerId) ?? null : null

      // If reassigning to a different worker → show confirmation modal
      if (fromWorker && toWorker && fromWorker.id !== toWorker.id) {
        setPendingDrop({ phase, fromWorker, toWorker, toUnassigned: false })
        return
      }

      // Direct action (assign from unassigned → worker, or worker → unassigned)
      const newWorkerId = targetUnassigned ? null : targetWorkerId

      reassign.mutate(
        { projectId: phase.projectId, phaseId: phase.id, assignedWorkerId: newWorkerId },
        {
          onSuccess: () => {
            const label = newWorkerId
              ? `Fase atribuída a ${toWorker?.user.name ?? 'worker'}`
              : 'Fase devolvida para pool'
            toast.success(label)
          },
          onError: () => toast.error('Erro ao reatribuir fase'),
        },
      )
    },
    [board, reassign, reschedule, assignProject, date, view, snapMinutes],
  )

  const confirmDrop = useCallback(() => {
    if (!pendingDrop) return
    const { phase, toWorker, toUnassigned, scheduleTimes } = pendingDrop
    const newWorkerId = toUnassigned ? null : (toWorker?.id ?? null)
    reassign.mutate(
      {
        projectId: phase.projectId,
        phaseId: phase.id,
        assignedWorkerId: newWorkerId,
        ...(scheduleTimes ?? {}),
      },
      {
        onSuccess: () => {
          toast.success(`Fase movida para ${toWorker?.user.name ?? 'sem responsável'}`)
          setPendingDrop(null)
        },
        onError: () => {
          toast.error('Erro ao mover fase')
          setPendingDrop(null)
        },
      },
    )
  }, [pendingDrop, reassign])

  const handleSchedulePhase = useCallback((phase: DispatchPhase) => {
    setScheduleModal({ phase })
  }, [])

  // Workers shown in sidebar + timeline (selection + search)
  const visibleWorkers = useMemo(() => {
    if (!board) return []
    let list = selectedWorkerId
      ? board.workers.filter((w) => w.id === selectedWorkerId)
      : board.workers
    const q = workerSearch.trim().toLowerCase()
    if (q) {
      list = list.filter((w) => w.user.name.toLowerCase().includes(q))
    }
    return list
  }, [board, selectedWorkerId, workerSearch])

  const isTimeline = view === 'day'

  return (
    <div className="flex h-full flex-col overflow-hidden">
      <Header
        leading={
          <div className="relative min-w-0 flex-1 max-w-[120px] sm:max-w-[200px] md:max-w-[240px]">
            <Search className="pointer-events-none absolute left-2.5 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-text-disabled" />
            <input
              type="search"
              value={workerSearch}
              onChange={(e) => setWorkerSearch(e.target.value)}
              placeholder="Buscar worker…"
              className="w-full rounded-input border border-border bg-surface py-1.5 pl-8 pr-3 text-xs text-text-primary placeholder-text-disabled focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>
        }
        trailing={
          <DispatchToolbar
            embedded
            date={date}
            view={view}
            includeCompleted={includeCompleted}
            skillFilter={skillFilter}
            availableSkills={availableSkills}
            isLoading={isLoading}
            onDateChange={setDate}
            onViewChange={setView}
            onToggleCompleted={() => setIncludeCompleted((v) => !v)}
            onSkillFilterChange={setSkillFilter}
            onRefresh={() => refetch()}
            rowHeight={rowHeightHydrated ? rowHeight : DEFAULT_ROW_HEIGHT}
            onRowHeightChange={rowHeightHydrated ? handleRowHeightChange : undefined}
            snapMinutes={snapMinutes}
            onSnapMinutesChange={handleSnapMinutesChange}
          />
        }
      />

      {/* Submitted projects banner */}
      {board && board.submittedCount > 0 && (
        <div className="flex items-center gap-2 px-4 py-2 bg-amber-500/10 border-b border-amber-500/20 text-xs text-amber-500 shrink-0">
          <AlertCircle className="w-3.5 h-3.5 shrink-0" />
          <span>
            <strong>{board.submittedCount}</strong>{' '}
            {board.submittedCount === 1 ? 'projeto aguarda' : 'projetos aguardam'} primeiro worker
          </span>
          <Link href="/matching" className="ml-auto flex items-center gap-1 font-medium hover:underline">
            Ir para matching <ArrowRight className="w-3 h-3" />
          </Link>
        </div>
      )}

      {/* Error state */}
      {isError && (
        <div className="flex items-center justify-center flex-1">
          <div className="text-center py-12">
            <AlertCircle className="w-10 h-10 text-error mx-auto mb-3" />
            <p className="text-sm text-text-secondary font-medium">Erro ao carregar o dispatch board</p>
            <button
              onClick={() => refetch()}
              className="mt-3 text-xs text-accent hover:underline"
            >
              Tentar novamente
            </button>
          </div>
        </div>
      )}

      {/* Main board */}
      {!isError && (
        <DndContext sensors={sensors} onDragStart={handleDragStart} onDragEnd={handleDragEnd}>
          <div className="flex min-h-0 flex-1 flex-col overflow-hidden">
              {/* Loading skeleton */}
              {isLoading && !board && (
                <div className="flex-1 flex items-center justify-center">
                  <div className="text-center">
                    <div className="w-8 h-8 border-2 border-accent border-t-transparent rounded-full animate-spin mx-auto mb-3" />
                    <p className="text-xs text-text-secondary">Carregando dispatch board…</p>
                  </div>
                </div>
              )}

              {board && (
                <div className="flex flex-col flex-1 overflow-hidden">
                  {/* Timeline grid — scroll synced with worker sidebar */}
                  <div className="flex-1 overflow-auto">
                    <div className="flex min-w-[720px]">
                      <WorkersSidebar
                        workers={visibleWorkers}
                        phasesByWorker={board.phasesByWorker}
                        selectedWorkerId={selectedWorkerId}
                        rowHeight={rowHeight}
                        onSelect={setSelectedWorkerId}
                        stickyScroll
                      />
                      <div className="relative min-w-0 flex-1 bg-content-bg">
                        {isTimeline && <TimelineHourAxis snapMinutes={snapMinutes} />}
                        {visibleWorkers.map((worker, rowIndex) => (
                          <div
                            key={worker.id}
                            className={cn('relative flex', rowIndex % 2 === 1 && 'bg-surface-hover/35')}
                          >
                            <WorkerRow
                              worker={worker}
                              phases={board.phasesByWorker[worker.id] ?? []}
                              view={view}
                              rowHeight={rowHeight}
                              snapMinutes={snapMinutes}
                              rangeStart={board.meta.rangeStart}
                              rangeEnd={board.meta.rangeEnd}
                              onScheduleClick={handleSchedulePhase}
                              onRescheduleEnd={(phase, newEndAt) => {
                                reschedule.mutate({
                                  projectId: phase.projectId,
                                  phaseId: phase.id,
                                  scheduledStartAt: phase.scheduledStartAt,
                                  scheduledEndAt: newEndAt,
                                })
                              }}
                            />
                          </div>
                        ))}

                        {visibleWorkers.length === 0 && !isLoading && (
                          <div className="flex h-48 flex-col items-center justify-center">
                            <Users className="mb-2 h-8 w-8 text-text-disabled" />
                            <p className="text-sm text-text-secondary">Nenhum worker disponível</p>
                          </div>
                        )}
                      </div>
                    </div>
                  </div>

                  {/* Unassigned phases panel */}
                  <UnassignedPhasesPanel
                    phases={board.unassignedPhases}
                    projectsWithoutPhases={board.projectsWithoutPhases ?? []}
                  />
                </div>
              )}
          </div>

          {/* Drag overlay — floating card while dragging */}
          <DragOverlay dropAnimation={null}>
            {activeDrag ? (
              <PhaseCard
                phase={activeDrag}
                variant={view === 'day' ? 'timeline' : 'board'}
                rowHeight={rowHeight}
                isOverlay
              />
            ) : activeDragProject ? (
              <div className="flex flex-col gap-1.5 rounded-card border border-error/30 bg-error/5 p-2.5 w-36 shadow-lg rotate-2 opacity-95">
                <div className="flex items-start justify-between gap-1">
                  <span className="text-[11px] font-semibold text-text-primary leading-tight line-clamp-2">
                    {activeDragProject.title}
                  </span>
                  <span className="shrink-0 rounded-full bg-error/15 px-1.5 py-0.5 text-[9px] font-bold uppercase tracking-wide text-error">
                    Sem fases
                  </span>
                </div>
                <div className="flex items-center gap-1 text-[10px] text-text-disabled">
                  <span className="truncate">{activeDragProject.client.name}</span>
                </div>
              </div>
            ) : null}
          </DragOverlay>
        </DndContext>
      )}

      {/* Reassign confirmation modal */}
      {pendingDrop && (
        <ReassignPhaseModal
          phase={pendingDrop.phase}
          fromWorker={pendingDrop.fromWorker}
          toWorker={pendingDrop.toWorker}
          toUnassigned={pendingDrop.toUnassigned}
          onConfirm={confirmDrop}
          onCancel={() => setPendingDrop(null)}
          isPending={reassign.isPending}
        />
      )}

      {/* Schedule time picker modal */}
      {scheduleModal && (
        <ScheduleTimeModal
          phase={scheduleModal.phase}
          onSave={(startAt, endAt) => {
            reschedule.mutate(
              {
                projectId: scheduleModal.phase.projectId,
                phaseId: scheduleModal.phase.id,
                scheduledStartAt: startAt,
                scheduledEndAt: endAt,
              },
              {
                onSuccess: () => {
                  toast.success('Horário salvo')
                  setScheduleModal(null)
                },
                onError: () => toast.error('Erro ao salvar horário'),
              },
            )
          }}
          onCancel={() => setScheduleModal(null)}
          isPending={reschedule.isPending}
        />
      )}
    </div>
  )
}

// ──────────────────────────────────────────────
// Schedule time picker modal
// ──────────────────────────────────────────────
interface ScheduleTimeModalProps {
  phase: DispatchPhase
  onSave: (startAt: string | null, endAt: string | null) => void
  onCancel: () => void
  isPending?: boolean
}

function ScheduleTimeModal({ phase, onSave, onCancel, isPending }: ScheduleTimeModalProps) {
  const todayBase = phase.scheduledStartAt
    ? phase.scheduledStartAt.slice(0, 10)
    : format(new Date(), 'yyyy-MM-dd')

  const [startDate, setStartDate] = useState(todayBase)
  const [startTime, setStartTime] = useState(
    phase.scheduledStartAt
      ? phase.scheduledStartAt.slice(11, 16)
      : '08:00',
  )
  const [endTime, setEndTime] = useState(
    phase.scheduledEndAt
      ? phase.scheduledEndAt.slice(11, 16)
      : '10:00',
  )

  function handleSave() {
    const [year, month, day] = startDate.split('-').map(Number)
    const [startH, startM] = startTime.split(':').map(Number)
    const [endH, endM] = endTime.split(':').map(Number)
    const startDateObj = new Date(year, month - 1, day, startH, startM, 0, 0)
    const endDateObj = new Date(year, month - 1, day, endH, endM, 0, 0)
    onSave(startDateObj.toISOString(), endDateObj.toISOString())
  }

  function handleClear() {
    onSave(null, null)
  }

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm"
      onClick={(e) => { if (e.target === e.currentTarget) onCancel() }}
    >
      <div className="bg-surface border border-border rounded-xl shadow-2xl w-full max-w-sm mx-4 overflow-hidden">
        <div className="px-5 py-4 border-b border-border">
          <h2 className="text-sm font-semibold text-text-primary">Definir horário</h2>
          <p className="text-xs text-text-secondary mt-0.5">
            {phase.name} · {phase.project.title}
          </p>
        </div>

        <div className="p-5 space-y-4">
          <div>
            <label className="text-xs text-text-secondary font-medium block mb-1">Data</label>
            <input
              type="date"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
              className="w-full px-3 py-2 text-sm bg-surface-hover border border-border rounded-input text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="text-xs text-text-secondary font-medium block mb-1">Início</label>
              <input
                type="time"
                value={startTime}
                onChange={(e) => setStartTime(e.target.value)}
                className="w-full px-3 py-2 text-sm bg-surface-hover border border-border rounded-input text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
              />
            </div>
            <div>
              <label className="text-xs text-text-secondary font-medium block mb-1">Fim</label>
              <input
                type="time"
                value={endTime}
                onChange={(e) => setEndTime(e.target.value)}
                className="w-full px-3 py-2 text-sm bg-surface-hover border border-border rounded-input text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
              />
            </div>
          </div>
        </div>

        <div className="flex gap-2 px-5 pb-5">
          {phase.scheduledStartAt && (
            <button
              onClick={handleClear}
              disabled={isPending}
              className="px-3 py-2 text-xs rounded-btn border border-error/40 text-error hover:bg-error-muted transition-colors disabled:opacity-50"
            >
              Remover horário
            </button>
          )}
          <button
            onClick={onCancel}
            disabled={isPending}
            className="flex-1 px-4 py-2 text-sm rounded-btn border border-border text-text-secondary hover:bg-surface-hover transition-colors disabled:opacity-50"
          >
            Cancelar
          </button>
          <button
            onClick={handleSave}
            disabled={isPending}
            className="flex-1 px-4 py-2 text-sm rounded-btn bg-accent text-white font-medium hover:bg-accent-hover transition-colors disabled:opacity-50"
          >
            {isPending ? 'Salvando…' : 'Salvar'}
          </button>
        </div>
      </div>
    </div>
  )
}
