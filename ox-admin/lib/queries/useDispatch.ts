import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface DispatchWorker {
  id: string
  skills: string[]
  available: boolean
  user: { id: string; name: string; avatarUrl?: string | null }
}

export interface DispatchPhaseMember {
  workerId: string
  name: string
  avatarUrl?: string | null
  role: 'lead' | 'member'
}

export interface DispatchCrew {
  id: string
  name: string
  members: { workerId: string; name: string; avatarUrl?: string | null }[]
}

export interface DispatchPhase {
  id: string
  projectId: string
  name: string
  status: 'pending' | 'in_progress' | 'under_review' | 'completed'
  order: number
  amount: number
  assignedWorkerId: string | null
  scheduledStartAt: string | null
  scheduledEndAt: string | null
  project: {
    id: string
    title: string
    location: string | null
    status: string
    deadline: string | null
    client: { id: string; name: string }
  }
  assignedWorker: {
    id: string
    user: { id: string; name: string; avatarUrl?: string | null }
  } | null
  /** Members of a team-assigned phase (when isTeam is true) */
  members?: DispatchPhaseMember[]
  /** The crew this phase was assigned from */
  crewId?: string | null
  /** True when phase has multiple active members (team lane) */
  isTeam?: boolean
  /** True when worker was soft-removed from team; shown read-only in individual lane */
  record?: boolean
}

export interface DispatchProjectWithoutPhases {
  id: string
  title: string
  location: string | null
  status: string
  deadline: string | null
  client: { id: string; name: string }
}

export interface DispatchBoard {
  workers: DispatchWorker[]
  phasesByWorker: Record<string, DispatchPhase[]>
  unassignedPhases: DispatchPhase[]
  submittedCount: number
  projectsWithoutPhases: DispatchProjectWithoutPhases[]
  meta: {
    date: string
    view: 'day' | 'week' | 'month'
    rangeStart: string
    rangeEnd: string
  }
  /** Crews defined in the organisation (may be absent on older backends) */
  crews?: DispatchCrew[]
  /** Phases grouped by crew id for team lanes */
  phasesByCrew?: Record<string, DispatchPhase[]>
}

export interface AssignProjectToWorkerInput {
  projectId: string
  workerId: string
}

export function useAssignProjectToWorker() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async ({ projectId, workerId }: AssignProjectToWorkerInput) => {
      const { data } = await api.post(`/matching/${projectId}/assign`, { workerId })
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export interface AssignPhaselessOnTimelineInput {
  projectId: string
  projectTitle: string
  workerId: string
  scheduledStartAt?: string
  scheduledEndAt?: string
}

/** Atribui obra sem fases: matching + fase inicial + worker/horário na timeline. */
export function useAssignPhaselessProjectOnTimeline() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: AssignPhaselessOnTimelineInput) => {
      await api.post(`/matching/${input.projectId}/assign`, { workerId: input.workerId })
      const { data: phase } = await api.post<{ id: string }>(
        `/projects/${input.projectId}/phases`,
        {
          name: input.projectTitle.trim() || 'Fase 1',
          amount: 0.01,
        },
      )
      const patch: Record<string, unknown> = { assignedWorkerId: input.workerId }
      if (input.scheduledStartAt) {
        patch.scheduledStartAt = input.scheduledStartAt
        patch.scheduledEndAt = input.scheduledEndAt ?? null
      }
      await api.patch(`/projects/${input.projectId}/phases/${phase.id}`, patch)
      return phase
    },
    onSettled: (_d, _e, input) => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
      qc.invalidateQueries({ queryKey: ['projects', input.projectId] })
      qc.invalidateQueries({ queryKey: ['assignments', 'project', input.projectId] })
    },
  })
}

export interface DispatchQuery {
  date?: string
  view?: 'day' | 'week' | 'month'
  includeCompleted?: boolean
  skills?: string
}

export function useDispatch(query: DispatchQuery = {}) {
  const params: Record<string, string> = {}
  if (query.date) params.date = query.date
  if (query.view) params.view = query.view
  if (query.includeCompleted) params.includeCompleted = 'true'
  if (query.skills) params.skills = query.skills
  // Alinha a janela do board ao dia local do operador (corrige fases que
  // "voltavam para a bandeja sozinhas" perto da borda do dia / em fusos ≠ UTC).
  // Não entra no queryKey para manter o cache estável entre SSR (UTC) e cliente.
  params.tzOffset = String(new Date().getTimezoneOffset())

  return useQuery({
    queryKey: ['dispatch', query],
    queryFn: async () => {
      const { data } = await api.get<DispatchBoard>('/dispatch', { params })
      return data
    },
    staleTime: 30_000,
  })
}

export interface ReassignPhaseInput {
  projectId: string
  phaseId: string
  assignedWorkerId: string | null
  scheduledStartAt?: string | null
  scheduledEndAt?: string | null
  /** Disband the crew on this phase (clear crewId + other members) so it becomes a solo assignment. */
  clearCrew?: boolean
}

export function useReassignPhase(query: DispatchQuery = {}) {
  const qc = useQueryClient()

  return useMutation({
    mutationFn: async (input: ReassignPhaseInput) => {
      const body: Record<string, unknown> = {}
      if ('assignedWorkerId' in input) body.assignedWorkerId = input.assignedWorkerId
      if ('scheduledStartAt' in input) body.scheduledStartAt = input.scheduledStartAt
      if ('scheduledEndAt' in input) body.scheduledEndAt = input.scheduledEndAt
      if (input.clearCrew) body.clearCrew = true
      const { data } = await api.patch(
        `/projects/${input.projectId}/phases/${input.phaseId}`,
        body,
      )
      return data
    },

    onMutate: async (input) => {
      await qc.cancelQueries({ queryKey: ['dispatch'] })
      const prevBoard = qc.getQueryData<DispatchBoard>(['dispatch', query])

      if (prevBoard) {
        const updated = applyOptimisticMove(prevBoard, input)
        qc.setQueryData<DispatchBoard>(['dispatch', query], updated)
      }

      return { prevBoard }
    },

    onError: (_e, _v, ctx) => {
      if (ctx?.prevBoard) {
        qc.setQueryData(['dispatch', query], ctx.prevBoard)
      }
    },

    onSettled: (_d, _e, input) => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
      qc.invalidateQueries({ queryKey: ['projects', input.projectId] })
      qc.invalidateQueries({ queryKey: ['assignments', 'project', input.projectId] })
    },
  })
}

export interface ReschedulePhaseInput {
  projectId: string
  phaseId: string
  scheduledStartAt: string | null
  scheduledEndAt: string | null
}

export function useReschedulePhase(query: DispatchQuery = {}) {
  const qc = useQueryClient()

  return useMutation({
    mutationFn: async (input: ReschedulePhaseInput) => {
      const { data } = await api.patch(
        `/projects/${input.projectId}/phases/${input.phaseId}`,
        { scheduledStartAt: input.scheduledStartAt, scheduledEndAt: input.scheduledEndAt },
      )
      return data
    },

    onMutate: async (input) => {
      await qc.cancelQueries({ queryKey: ['dispatch'] })
      const prevBoard = qc.getQueryData<DispatchBoard>(['dispatch', query])
      if (prevBoard) {
        qc.setQueryData<DispatchBoard>(['dispatch', query], applyOptimisticReschedule(prevBoard, input))
      }
      return { prevBoard }
    },

    onError: (_e, _v, ctx) => {
      if (ctx?.prevBoard) qc.setQueryData(['dispatch', query], ctx.prevBoard)
    },

    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export interface UpdatePhaseDetailsInput {
  /** Current project the phase belongs to (used in the request path). */
  projectId: string
  phaseId: string
  /** Only the fields the user actually changed. `projectId` here = move target. */
  changes: {
    name?: string
    assignedWorkerId?: string | null
    scheduledStartAt?: string | null
    scheduledEndAt?: string | null
    projectId?: string
  }
}

/** Full edit of a phase from the detail modal (name, worker, schedule, move to another project). */
export function useUpdatePhaseDetails() {
  const qc = useQueryClient()

  return useMutation({
    mutationFn: async (input: UpdatePhaseDetailsInput) => {
      const { data } = await api.patch(
        `/projects/${input.projectId}/phases/${input.phaseId}`,
        input.changes,
      )
      return data
    },
    onSettled: (_d, _e, input) => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['projects', input.projectId] })
      if (input.changes.projectId) {
        qc.invalidateQueries({ queryKey: ['projects', input.changes.projectId] })
      }
    },
  })
}

/** Phase status follows a strict state machine on the backend; uses the dedicated endpoint. */
export function useUpdatePhaseStatus() {
  const qc = useQueryClient()

  return useMutation({
    mutationFn: async ({ phaseId, status }: { phaseId: string; status: DispatchPhase['status'] }) => {
      const { data } = await api.patch(`/phases/${phaseId}/status`, { status })
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
      qc.invalidateQueries({ queryKey: ['projects'] })
    },
  })
}

// ─── Team / phase-member mutations ────────────────────────────────────────────

export interface AssignCrewToPhaseInput {
  projectId: string
  phaseId: string
  crewId: string
  leadWorkerId?: string
  scheduledStartAt?: string | null
  scheduledEndAt?: string | null
}

export function useAssignCrewToPhase() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: AssignCrewToPhaseInput) => {
      const { data } = await api.post(
        `/projects/${input.projectId}/phases/${input.phaseId}/assign-crew`,
        {
          crewId: input.crewId,
          ...(input.leadWorkerId ? { leadWorkerId: input.leadWorkerId } : {}),
          ...(input.scheduledStartAt !== undefined ? { scheduledStartAt: input.scheduledStartAt } : {}),
          ...(input.scheduledEndAt !== undefined ? { scheduledEndAt: input.scheduledEndAt } : {}),
        },
      )
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export interface AddPhaseMemberInput {
  projectId: string
  phaseId: string
  workerId: string
  role?: 'lead' | 'member'
}

export function useAddPhaseMember() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: AddPhaseMemberInput) => {
      const { data } = await api.post(
        `/projects/${input.projectId}/phases/${input.phaseId}/members`,
        { workerId: input.workerId, ...(input.role ? { role: input.role } : {}) },
      )
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export interface RemovePhaseMemberInput {
  projectId: string
  phaseId: string
  workerId: string
}

export function useRemovePhaseMember() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: RemovePhaseMemberInput) => {
      const { data } = await api.delete(
        `/projects/${input.projectId}/phases/${input.phaseId}/members/${input.workerId}`,
      )
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export interface SetPhaseLeadInput {
  projectId: string
  phaseId: string
  workerId: string
}

export function useSetPhaseLead() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: SetPhaseLeadInput) => {
      const { data } = await api.patch(
        `/projects/${input.projectId}/phases/${input.phaseId}/lead`,
        { workerId: input.workerId },
      )
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

function applyOptimisticMove(board: DispatchBoard, input: ReassignPhaseInput): DispatchBoard {
  const allPhases = [
    ...board.unassignedPhases,
    ...Object.values(board.phasesByWorker).flat(),
    ...Object.values(board.phasesByCrew ?? {}).flat(),
  ]
  const phase = allPhases.find((p) => p.id === input.phaseId)
  if (!phase) return board

  const updatedPhase: DispatchPhase = {
    ...phase,
    assignedWorkerId: input.assignedWorkerId,
    scheduledStartAt: input.scheduledStartAt !== undefined ? input.scheduledStartAt : phase.scheduledStartAt,
    scheduledEndAt: input.scheduledEndAt !== undefined ? input.scheduledEndAt : phase.scheduledEndAt,
    // Disbanding the crew turns the phase into a solo assignment.
    ...(input.clearCrew ? { crewId: null, isTeam: false, members: [] } : {}),
    assignedWorker: input.assignedWorkerId
      ? board.workers.find((w) => w.id === input.assignedWorkerId)
        ? {
            id: input.assignedWorkerId,
            user: board.workers.find((w) => w.id === input.assignedWorkerId)!.user,
          }
        : phase.assignedWorker
      : null,
  }

  const newPhasesByWorker: Record<string, DispatchPhase[]> = {}
  for (const [wId, phases] of Object.entries(board.phasesByWorker)) {
    newPhasesByWorker[wId] = phases.filter((p) => p.id !== input.phaseId)
  }

  // Always drop the phase from every crew lane it might currently sit in —
  // covers crew → worker moves so the card doesn't ghost in both lanes.
  const newPhasesByCrew: Record<string, DispatchPhase[]> = {}
  for (const [cId, phases] of Object.entries(board.phasesByCrew ?? {})) {
    newPhasesByCrew[cId] = phases.filter((p) => p.id !== input.phaseId)
  }

  let newUnassigned = board.unassignedPhases.filter((p) => p.id !== input.phaseId)

  if (input.assignedWorkerId) {
    if (!newPhasesByWorker[input.assignedWorkerId]) {
      newPhasesByWorker[input.assignedWorkerId] = []
    }
    newPhasesByWorker[input.assignedWorkerId] = [
      ...newPhasesByWorker[input.assignedWorkerId],
      updatedPhase,
    ]
  } else {
    newUnassigned = [...newUnassigned, updatedPhase]
  }

  return { ...board, phasesByWorker: newPhasesByWorker, phasesByCrew: newPhasesByCrew, unassignedPhases: newUnassigned }
}

function applyOptimisticReschedule(board: DispatchBoard, input: ReschedulePhaseInput): DispatchBoard {
  const updateInList = (phases: DispatchPhase[]) =>
    phases.map((p) =>
      p.id === input.phaseId
        ? { ...p, scheduledStartAt: input.scheduledStartAt, scheduledEndAt: input.scheduledEndAt }
        : p,
    )

  const newPhasesByWorker: Record<string, DispatchPhase[]> = {}
  for (const [wId, phases] of Object.entries(board.phasesByWorker)) {
    newPhasesByWorker[wId] = updateInList(phases)
  }

  // Crew lanes need the same optimistic reschedule (resize) so a crew phase
  // updates its width immediately instead of waiting for the refetch.
  const newPhasesByCrew: Record<string, DispatchPhase[]> = {}
  for (const [cId, phases] of Object.entries(board.phasesByCrew ?? {})) {
    newPhasesByCrew[cId] = updateInList(phases)
  }

  return {
    ...board,
    phasesByWorker: newPhasesByWorker,
    phasesByCrew: newPhasesByCrew,
    unassignedPhases: updateInList(board.unassignedPhases),
  }
}
