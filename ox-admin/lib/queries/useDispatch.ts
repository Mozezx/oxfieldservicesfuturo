import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface DispatchWorker {
  id: string
  skills: string[]
  available: boolean
  user: { id: string; name: string; avatarUrl?: string | null }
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
}

export function useReassignPhase(query: DispatchQuery = {}) {
  const qc = useQueryClient()

  return useMutation({
    mutationFn: async (input: ReassignPhaseInput) => {
      const body: Record<string, unknown> = {}
      if ('assignedWorkerId' in input) body.assignedWorkerId = input.assignedWorkerId
      if ('scheduledStartAt' in input) body.scheduledStartAt = input.scheduledStartAt
      if ('scheduledEndAt' in input) body.scheduledEndAt = input.scheduledEndAt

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

function applyOptimisticMove(board: DispatchBoard, input: ReassignPhaseInput): DispatchBoard {
  const allPhases = [
    ...board.unassignedPhases,
    ...Object.values(board.phasesByWorker).flat(),
  ]
  const phase = allPhases.find((p) => p.id === input.phaseId)
  if (!phase) return board

  const updatedPhase: DispatchPhase = {
    ...phase,
    assignedWorkerId: input.assignedWorkerId,
    scheduledStartAt: input.scheduledStartAt !== undefined ? input.scheduledStartAt : phase.scheduledStartAt,
    scheduledEndAt: input.scheduledEndAt !== undefined ? input.scheduledEndAt : phase.scheduledEndAt,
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

  return { ...board, phasesByWorker: newPhasesByWorker, unassignedPhases: newUnassigned }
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

  return {
    ...board,
    phasesByWorker: newPhasesByWorker,
    unassignedPhases: updateInList(board.unassignedPhases),
  }
}
