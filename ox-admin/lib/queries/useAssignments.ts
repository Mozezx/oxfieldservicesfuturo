import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'
import type { Worker } from './useWorkers'

export type AssignmentRole = 'lead_worker' | 'field_worker' | 'supervisor'

export interface ProjectAssignmentRow {
  id: string
  projectId: string
  workerId: string
  role: AssignmentRole
  assignedAt: string
  worker: {
    id: string
    skills: string[]
    rating: unknown
    available: boolean
    user: {
      id: string
      name: string
      email: string
      avatarUrl?: string | null
    }
  }
}

export function useProjectAssignments(projectId: string) {
  return useQuery({
    queryKey: ['assignments', 'project', projectId],
    queryFn: async () => {
      const { data } = await api.get<ProjectAssignmentRow[]>(
        `/projects/${projectId}/assignments`,
      )
      return Array.isArray(data) ? data : []
    },
    enabled: !!projectId,
  })
}

export function useWorkersPicker(take = 500) {
  return useQuery({
    queryKey: ['workers', 'picker', take],
    queryFn: async () => {
      const { data } = await api.get<{ data?: unknown[] }>('/workers', {
        params: { take },
      })
      const payload = data as { data?: Worker[] } | Worker[]
      const rows = Array.isArray(payload) ? payload : payload?.data
      return Array.isArray(rows) ? rows : []
    },
  })
}

export function useAssignProjectWorker(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: { workerId: string; role?: AssignmentRole }) => {
      const { data } = await api.post(`/projects/${projectId}/assignments`, input)
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['assignments', 'project', projectId] })
      qc.invalidateQueries({ queryKey: ['assignments', 'worker'] })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export function useUnassignProjectWorker(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (workerId: string) => {
      const { data } = await api.delete(
        `/projects/${projectId}/assignments/${workerId}`,
      )
      return data
    },
    onMutate: async (workerId) => {
      await qc.cancelQueries({ queryKey: ['assignments', 'project', projectId] })
      const prevAssignments = qc.getQueryData<ProjectAssignmentRow[]>([
        'assignments',
        'project',
        projectId,
      ])
      if (prevAssignments) {
        qc.setQueryData(
          ['assignments', 'project', projectId],
          prevAssignments.filter((a) => a.workerId !== workerId),
        )
      }
      return { prevAssignments }
    },
    onError: (_e, _w, ctx) => {
      if (ctx?.prevAssignments) {
        qc.setQueryData(
          ['assignments', 'project', projectId],
          ctx.prevAssignments,
        )
      }
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['assignments', 'project', projectId] })
      qc.invalidateQueries({ queryKey: ['assignments', 'worker'] })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}
