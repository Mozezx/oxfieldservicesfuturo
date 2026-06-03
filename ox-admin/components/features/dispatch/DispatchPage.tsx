'use client'

import { useState, useCallback, useMemo, useEffect } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { format } from 'date-fns'
import {
  DndContext,
  DragOverlay,
  PointerSensor,
  pointerWithin,
  useSensor,
  useSensors,
  type DragEndEvent,
  type DragStartEvent,
} from '@dnd-kit/core'
import { AlertCircle, ArrowRight, FolderX, Search, Users } from 'lucide-react'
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
  useAssignPhaselessProjectOnTimeline,
  useAssignCrewToPhase,
  type DispatchPhase,
  type DispatchProjectWithoutPhases,
  type DispatchWorker,
  type DispatchQuery,
} from '@/lib/queries/useDispatch'

import { DispatchToolbar, type DispatchView, type EntityFilter } from './DispatchToolbar'
import { WorkersSidebar } from './WorkersSidebar'
import { WorkerRow, TimelineHourAxis } from './WorkerRow'
import { CrewRow } from './CrewRow'
import { UnassignedPhasesPanel } from './UnassignedPhasesPanel'
import { PhaseCard } from './PhaseCard'
import { ReassignPhaseModal } from './ReassignPhaseModal'
import { PhaseDetailModal } from './PhaseDetailModal'
import { NewProjectModal } from './NewProjectModal'
import { PhaselessProjectDetailModal } from './PhaselessProjectDetailModal'
import { AssignPhaselessProjectModal } from './AssignPhaselessProjectModal'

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

interface PendingProjectDrop {
  project: DispatchProjectWithoutPhases
  toWorker: DispatchWorker
  scheduleTimes?: { scheduledStartAt: string; scheduledEndAt: string }
}

const SNAP_MINUTES_STORAGE_KEY = 'ox-admin-dispatch-snap-minutes'

function resolveTimelineDropPct(event: DragEndEvent): number | null {
  const over = event.over
  if (!over?.data.current) return null
  const overType = over.data.current.type as string | undefined
  if (overType !== 'worker-row' && overType !== 'crew-row') return null

  // Use event.over.rect (the droppable's measured rect) as the row bounds —
  // it's always available regardless of which element the card came from.
  const rowRect = over.rect
  if (!rowRect || rowRect.width <= 0) return null

  // Horizontal center of the dragged card in viewport coordinates.
  // Prefer translated rect; fall back to initial + delta (covers drags from panels
  // where the draggable element hasn't moved in the DOM, only the DragOverlay did).
  const translated = event.active.rect.current.translated
  const initial = event.active.rect.current.initial
  let centerX: number
  if (translated) {
    centerX = translated.left + translated.width / 2
  } else if (initial) {
    centerX = initial.left + (event.delta?.x ?? 0) + initial.width / 2
  } else {
    return null
  }

  return pointerPctInRow(centerX, rowRect)
}

/**
 * Primeira fase da lane cujo intervalo agendado se sobrepõe a [startIso, endIso),
 * ignorando a própria fase movida (`excludePhaseId`). Fases sem horário não contam.
 * Regra: duas fases não podem ocupar o mesmo lugar (intervalo) na mesma lane.
 */
function findOverlappingPhase(
  lanePhases: DispatchPhase[],
  startIso: string,
  endIso: string,
  excludePhaseId: string,
): DispatchPhase | null {
  const cs = new Date(startIso).getTime()
  const ce = new Date(endIso).getTime()
  if (!(cs < ce)) return null
  for (const p of lanePhases) {
    if (p.id === excludePhaseId || !p.scheduledStartAt) continue
    const es = new Date(p.scheduledStartAt).getTime()
    const ee = p.scheduledEndAt ? new Date(p.scheduledEndAt).getTime() : es + 60 * 60 * 1000
    if (cs < ee && es < ce) return p
  }
  return null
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
  const [snapMinutes, setSnapMinutes] = useState<SnapMinutes>(DEFAULT_SNAP_MINUTES)

  const [entityFilter, setEntityFilter] = useState<EntityFilter>('all')
  const [activeDrag, setActiveDrag] = useState<DispatchPhase | null>(null)
  const [activeDragProject, setActiveDragProject] = useState<DispatchProjectWithoutPhases | null>(null)
  const [pendingDrop, setPendingDrop] = useState<PendingDrop | null>(null)
  const [pendingProjectDrop, setPendingProjectDrop] = useState<PendingProjectDrop | null>(null)
  const [scheduleModal, setScheduleModal] = useState<ScheduleModalState | null>(null)
  const [detailPhase, setDetailPhase] = useState<DispatchPhase | null>(null)
  const [newProjectOpen, setNewProjectOpen] = useState(false)
  const [phaselessProject, setPhaselessProject] = useState<DispatchProjectWithoutPhases | null>(null)

  const queryClient = useQueryClient()

  const query: DispatchQuery = useMemo(() => ({
    date,
    view,
    includeCompleted,
    skills: skillFilter || undefined,
  }), [date, view, includeCompleted, skillFilter])

  const { data: board, isLoading, refetch, isError } = useDispatch(query)
  const reassign = useReassignPhase(query)
  const reschedule = useReschedulePhase(query)
  const assignPhaselessOnTimeline = useAssignPhaselessProjectOnTimeline()
  const assignCrew = useAssignCrewToPhase()

  const sensors = useSensors(
    useSensor(PointerSensor, { activationConstraint: { distance: 8 } }),
  )

  useEffect(() => {
    try {
      const storedSnap = localStorage.getItem(SNAP_MINUTES_STORAGE_KEY)
      if (storedSnap) setSnapMinutes(Number(storedSnap) as SnapMinutes)
    } catch {
      /* ignore */
    }
  }, [])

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
        if (!ASSIGNABLE_PROJECT_STATUSES.has(project.status)) return

        const overData = over.data.current as { workerId?: string; type?: string } | undefined
        if (overData?.type === 'worker-row' && overData.workerId) {
          const toWorker = board.workers.find((w) => w.id === overData.workerId) ?? null
          if (!toWorker) return

          const timelinePct = view === 'day' ? resolveTimelineDropPct(event) : null
          const scheduleTimes =
            timelinePct !== null
              ? pctToScheduleTimes(timelinePct, date, 60 * 60 * 1000, snapMinutes)
              : undefined

          if (scheduleTimes) {
            const clash = findOverlappingPhase(
              board.phasesByWorker[toWorker.id] ?? [],
              scheduleTimes.scheduledStartAt,
              scheduleTimes.scheduledEndAt,
              '',
            )
            if (clash) {
              toast.error(`Horário ocupado por "${clash.name}" na lane de ${toWorker.user.name}`)
              return
            }
          }

          setPendingProjectDrop({ project, toWorker, scheduleTimes })
        }
        return
      }

      const phase = active.data.current?.phase as DispatchPhase | undefined
      if (!phase) return

      // Block locked phases
      if (LOCKED_PHASE_STATUSES.has(phase.status)) return
      if (!ASSIGNABLE_PROJECT_STATUSES.has(phase.project.status)) return

      const overId = String(over.id)
      const overData = over.data.current as { workerId?: string; crewId?: string; type?: string } | undefined
      const overType = overData?.type

      // ── Handle drop on crew row → assign crew to phase ──────────────────────
      if (overType === 'crew-row' && overData?.crewId) {
        const crewId = overData.crewId
        const timelinePct = view === 'day' ? resolveTimelineDropPct(event) : null
        const times =
          timelinePct !== null
            ? pctToScheduleTimes(timelinePct, date, phaseDurationMs(phase), snapMinutes)
            : undefined
        if (times) {
          const clash = findOverlappingPhase(
            board.phasesByCrew?.[crewId] ?? [],
            times.scheduledStartAt,
            times.scheduledEndAt,
            phase.id,
          )
          if (clash) {
            toast.error(`Horário ocupado por "${clash.name}" na faixa da equipe`)
            return
          }
        }
        assignCrew.mutate(
          {
            projectId: phase.projectId,
            phaseId: phase.id,
            crewId,
            ...(times ?? {}),
          },
          {
            onSuccess: () => {
              const crew = board.crews?.find((c) => c.id === crewId)
              toast.success(`Fase atribuída à equipe ${crew?.name ?? crewId}`)
            },
            onError: () => toast.error('Erro ao atribuir equipe'),
          },
        )
        return
      }

      // ── Crew-lane phase dropped on an individual worker lane → convert to solo ──
      // Clears the team (crewId + other members) so the phase leaves the crew lane
      // and becomes an individual assignment for the dropped-on worker (+ drop time).
      if (overType === 'worker-row' && overData?.workerId && phase.crewId) {
        const toWorkerId = overData.workerId
        const toWorker = board.workers.find((w) => w.id === toWorkerId) ?? null
        const timelinePct = view === 'day' ? resolveTimelineDropPct(event) : null
        const times =
          timelinePct !== null
            ? pctToScheduleTimes(timelinePct, date, phaseDurationMs(phase), snapMinutes)
            : undefined
        if (times) {
          const clash = findOverlappingPhase(
            board.phasesByWorker[toWorkerId] ?? [],
            times.scheduledStartAt,
            times.scheduledEndAt,
            phase.id,
          )
          if (clash) {
            toast.error(`Horário ocupado por "${clash.name}" na lane de ${toWorker?.user.name ?? 'worker'}`)
            return
          }
        }
        reassign.mutate(
          {
            projectId: phase.projectId,
            phaseId: phase.id,
            assignedWorkerId: toWorkerId,
            clearCrew: true,
            ...(times ?? {}),
          },
          {
            onSuccess: () => toast.success(`Fase movida da equipe para ${toWorker?.user.name ?? 'worker'}`),
            onError: () => toast.error('Erro ao mover fase'),
          },
        )
        return
      }

      const targetWorkerId = overType === 'worker-row' ? overData?.workerId ?? null : null
      const targetUnassigned = overId === 'unassigned' || overType === 'unassigned'
      const timelinePct = view === 'day' ? resolveTimelineDropPct(event) : null

      if (targetWorkerId && timelinePct !== null) {
        const durationMs = phaseDurationMs(phase)
        const times = pctToScheduleTimes(timelinePct, date, durationMs, snapMinutes)
        const toWorker = board.workers.find((w) => w.id === targetWorkerId) ?? null

        const clash = findOverlappingPhase(
          board.phasesByWorker[targetWorkerId] ?? [],
          times.scheduledStartAt,
          times.scheduledEndAt,
          phase.id,
        )
        if (clash) {
          toast.error(`Horário ocupado por "${clash.name}" na lane de ${toWorker?.user.name ?? 'worker'}`)
          return
        }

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
    [board, reassign, reschedule, assignCrew, date, view, snapMinutes],
  )

  const confirmProjectDrop = useCallback(() => {
    if (!pendingProjectDrop) return
    const { project, toWorker, scheduleTimes } = pendingProjectDrop
    assignPhaselessOnTimeline.mutate(
      {
        projectId: project.id,
        projectTitle: project.title,
        workerId: toWorker.id,
        scheduledStartAt: scheduleTimes?.scheduledStartAt,
        scheduledEndAt: scheduleTimes?.scheduledEndAt,
      },
      {
        onSuccess: () => {
          toast.success(`${project.title} atribuída a ${toWorker.user.name}`)
          setPendingProjectDrop(null)
        },
        onError: () => {
          toast.error('Erro ao atribuir obra')
          setPendingProjectDrop(null)
        },
      },
    )
  }, [pendingProjectDrop, assignPhaselessOnTimeline])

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

  // Workers shown in sidebar + timeline (selection + search + entity filter)
  const visibleWorkers = useMemo(() => {
    if (!board || entityFilter === 'crews') return []
    let list = selectedWorkerId
      ? board.workers.filter((w) => w.id === selectedWorkerId)
      : board.workers
    const q = workerSearch.trim().toLowerCase()
    if (q) {
      list = list.filter((w) => w.user.name.toLowerCase().includes(q))
    }
    return list
  }, [board, selectedWorkerId, workerSearch, entityFilter])

  // Crews shown in sidebar + timeline (entity filter)
  const visibleCrews = useMemo(() => {
    if (!board || entityFilter === 'workers') return []
    return board.crews ?? []
  }, [board, entityFilter])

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
            snapMinutes={snapMinutes}
            onSnapMinutesChange={handleSnapMinutesChange}
            onNewProject={() => setNewProjectOpen(true)}
            entityFilter={entityFilter}
            onEntityFilterChange={setEntityFilter}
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
        <DndContext sensors={sensors} collisionDetection={pointerWithin} onDragStart={handleDragStart} onDragEnd={handleDragEnd}>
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
                        rowHeight={DEFAULT_ROW_HEIGHT}
                        onSelect={setSelectedWorkerId}
                        stickyScroll
                        crews={visibleCrews}
                        phasesByCrew={board.phasesByCrew}
                        hideWorkerLegend={entityFilter === 'crews'}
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
                              rowHeight={DEFAULT_ROW_HEIGHT}
                              snapMinutes={snapMinutes}
                              rangeStart={board.meta.rangeStart}
                              rangeEnd={board.meta.rangeEnd}
                              onScheduleClick={handleSchedulePhase}
                              onPhaseClick={setDetailPhase}
                              onRescheduleEnd={(phase, newEndAt) => {
                                if (phase.scheduledStartAt) {
                                  const clash = findOverlappingPhase(
                                    board.phasesByWorker[worker.id] ?? [],
                                    phase.scheduledStartAt,
                                    newEndAt,
                                    phase.id,
                                  )
                                  if (clash) {
                                    toast.error(`Não dá para estender: sobrepõe "${clash.name}"`)
                                    return
                                  }
                                }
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

                        {visibleWorkers.length === 0 && visibleCrews.length === 0 && !isLoading && (
                          <div className="flex h-48 flex-col items-center justify-center">
                            <Users className="mb-2 h-8 w-8 text-text-disabled" />
                            <p className="text-sm text-text-secondary">
                              {entityFilter === 'crews' ? 'Nenhuma equipe disponível' : 'Nenhum worker disponível'}
                            </p>
                          </div>
                        )}

                        {/* Crew rows (team lanes) */}
                        {visibleCrews.length > 0 && (
                          <>
                            {visibleCrews.map((crew, rowIndex) => (
                              <div
                                key={crew.id}
                                className={cn('relative flex', rowIndex % 2 === 1 && 'bg-surface-hover/35')}
                              >
                                <CrewRow
                                  crew={crew}
                                  phases={board.phasesByCrew?.[crew.id] ?? []}
                                  view={view}
                                  rowHeight={DEFAULT_ROW_HEIGHT}
                                  snapMinutes={snapMinutes}
                                  rangeStart={board.meta.rangeStart}
                                  onPhaseClick={setDetailPhase}
                                  onRescheduleEnd={(phase, newEndAt) => {
                                    if (phase.scheduledStartAt) {
                                      const clash = findOverlappingPhase(
                                        board.phasesByCrew?.[crew.id] ?? [],
                                        phase.scheduledStartAt,
                                        newEndAt,
                                        phase.id,
                                      )
                                      if (clash) {
                                        toast.error(`Não dá para estender: sobrepõe "${clash.name}"`)
                                        return
                                      }
                                    }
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
                          </>
                        )}
                      </div>
                    </div>
                  </div>

                  {/* Unassigned phases panel */}
                  <UnassignedPhasesPanel
                    phases={board.unassignedPhases}
                    projectsWithoutPhases={board.projectsWithoutPhases ?? []}
                    onPhaseClick={setDetailPhase}
                    onPhaselessProjectClick={setPhaselessProject}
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
                rowHeight={DEFAULT_ROW_HEIGHT}
                isOverlay
              />
            ) : activeDragProject ? (
              <div className="w-44 rotate-2 rounded-md border border-border border-l-[3px] border-l-error bg-surface p-3 opacity-95 shadow-xl ring-1 ring-accent/40">
                <div className="mb-1.5 flex items-start justify-between gap-2">
                  <span className="font-mono text-[10px] text-text-muted">Obra</span>
                  <span className="inline-flex shrink-0 items-center gap-1 rounded-full bg-error/15 px-1.5 py-0.5 text-[10px] font-medium text-error">
                    <FolderX className="h-3 w-3" />
                    Sem fases
                  </span>
                </div>
                <p className="mb-1 line-clamp-1 text-sm font-semibold leading-snug text-text-primary">
                  {activeDragProject.title}
                </p>
                <p className="line-clamp-1 text-xs text-text-secondary">
                  {activeDragProject.client.name}
                </p>
              </div>
            ) : null}
          </DragOverlay>
        </DndContext>
      )}

      {/* New project modal — board stays mounted behind it */}
      <NewProjectModal
        open={newProjectOpen}
        onClose={() => setNewProjectOpen(false)}
        onCreated={() => {
          setNewProjectOpen(false)
          queryClient.invalidateQueries({ queryKey: ['dispatch'] })
          toast.success('Obra criada')
        }}
      />

      {pendingProjectDrop && (
        <AssignPhaselessProjectModal
          project={pendingProjectDrop.project}
          toWorker={pendingProjectDrop.toWorker}
          scheduleTimes={pendingProjectDrop.scheduleTimes}
          onConfirm={confirmProjectDrop}
          onCancel={() => setPendingProjectDrop(null)}
          isPending={assignPhaselessOnTimeline.isPending}
        />
      )}

      {phaselessProject && (
        <PhaselessProjectDetailModal
          project={phaselessProject}
          onClose={() => setPhaselessProject(null)}
          onSaved={() => queryClient.invalidateQueries({ queryKey: ['dispatch'] })}
        />
      )}

      {/* Phase detail / edit modal */}
      {detailPhase && board && (
        <PhaseDetailModal
          phase={detailPhase}
          workers={board.workers}
          crews={board.crews ?? []}
          onClose={() => setDetailPhase(null)}
        />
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
