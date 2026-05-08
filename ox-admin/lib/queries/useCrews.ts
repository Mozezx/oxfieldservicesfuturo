import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import api from '../api'
import type { AssignmentRole } from './useAssignments'

export interface CrewMemberRow {
  crewId: string
  workerId: string
  addedAt: string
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

export interface CrewRow {
  id: string
  name: string
  description: string | null
  organizationId: string
  createdAt: string
  createdBy: string
  members: CrewMemberRow[]
}

export interface AssignCrewResult {
  assigned: string[]
  skippedDuplicate: string[]
  skippedUnavailable: string[]
}

export function useCrewsList(options?: { enabled?: boolean }) {
  return useQuery({
    queryKey: ['crews'],
    queryFn: async () => {
      const { data } = await api.get<CrewRow[]>('/crews')
      return Array.isArray(data) ? data : []
    },
    enabled: options?.enabled ?? true,
  })
}

export function useCreateCrew() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: { name: string; description?: string }) => {
      const { data } = await api.post<CrewRow>('/crews', input)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['crews'] })
    },
  })
}

export function useUpdateCrew() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: {
      crewId: string
      name?: string
      description?: string
    }) => {
      const { data } = await api.patch<CrewRow>(`/crews/${input.crewId}`, {
        name: input.name,
        description: input.description,
      })
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['crews'] })
    },
  })
}

export function useDeleteCrew() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      const { data } = await api.delete(`/crews/${id}`)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['crews'] })
    },
  })
}

export function useAddCrewMember(crewId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (workerId: string) => {
      const { data } = await api.post<CrewRow>(`/crews/${crewId}/members`, {
        workerId,
      })
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['crews'] })
    },
  })
}

export function useRemoveCrewMember(crewId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (workerId: string) => {
      const { data } = await api.delete(`/crews/${crewId}/members/${workerId}`)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['crews'] })
    },
  })
}

export function useAssignCrewToProject(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: { crewId: string; role?: AssignmentRole }) => {
      const { data } = await api.post<AssignCrewResult>(
        `/projects/${projectId}/assign-crew`,
        input,
      )
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['assignments', 'project', projectId] })
      qc.invalidateQueries({ queryKey: ['assignments', 'worker'] })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['candidates', projectId] })
    },
  })
}
