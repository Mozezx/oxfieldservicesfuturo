import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'
import type { Project } from './useProjects'

export type WorkerAccessTier = 'standard' | 'restricted'

export interface Worker {
  id: string
  skills: string[]
  rating: number
  shelterCertified: boolean
  available: boolean
  accessTier: WorkerAccessTier
  user: { id: string; name: string; email: string; phone?: string }
  _count?: { contracts: number; assignments?: number }
}

export interface Candidate extends Worker {
  matchScore: number
  matchingSkills: string[]
  missingSkills: string[]
}

export async function fetchWorkersList(): Promise<Worker[]> {
  const { data } = await api.get('/workers')
  return (Array.isArray(data) ? data : data?.data ?? data?.items ?? []) as Worker[]
}

export function useWorkers() {
  return useQuery({
    queryKey: ['workers'],
    queryFn: fetchWorkersList,
  })
}

export function useWorker(id: string) {
  return useQuery({
    queryKey: ['workers', id],
    queryFn: async () => {
      const { data } = await api.get(`/workers/${id}`)
      return data as Worker
    },
    enabled: !!id,
  })
}

export function useCandidates(
  projectId: string,
  options?: { enabled?: boolean },
) {
  return useQuery({
    queryKey: ['candidates', projectId],
    queryFn: async () => {
      const { data } = await api.get(`/matching/${projectId}/candidates`)
      return data as Candidate[]
    },
    enabled:
      !!projectId && (options?.enabled !== undefined ? options.enabled : true),
  })
}

export function useAssignWorker() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ projectId, workerId }: { projectId: string; workerId: string }) =>
      api.post(`/matching/${projectId}/assign`, { workerId }),
    onMutate: async ({ projectId }) => {
      await qc.cancelQueries({ queryKey: ['projects', projectId] })
      const previous = qc.getQueryData<Project>(['projects', projectId])
      if (previous) {
        qc.setQueryData<Project>(['projects', projectId], {
          ...previous,
          status: 'contract_signed',
        })
      }
      return { previous }
    },
    onError: (_e, { projectId }, ctx) => {
      if (ctx?.previous) {
        qc.setQueryData(['projects', projectId], ctx.previous)
      }
    },
    onSettled: (_d, _e, { projectId }) => {
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['candidates'] })
      qc.invalidateQueries({
        queryKey: ['assignments', 'project', projectId],
      })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
    },
  })
}

export interface UpdateWorkerInput {
  available?: boolean
  shelterCertified?: boolean
  skills?: string[]
  accessTier?: WorkerAccessTier
}

export interface CreateWorkerInput {
  name: string
  email: string
  password: string
  phone?: string
  skills?: string[]
}

export interface CreateWorkerResponse {
  user: {
    id: string
    name: string
    email: string
    phone: string | null
    role: string
    authId: string
  }
  worker: {
    id: string
    skills: string[]
    rating: number
    shelterCertified: boolean
    available: boolean
    accessTier: WorkerAccessTier
  }
  isNew: true
}

export function useCreateWorker() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: CreateWorkerInput) => {
      const { data } = await api.post<CreateWorkerResponse>('/admin/workers', input)
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['workers'] })
    },
  })
}

export function useDeleteWorker() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (workerId: string) => {
      const { data } = await api.delete<{ deleted: true }>(
        `/admin/workers/${workerId}`,
      )
      return data
    },
    onSettled: (_d, _e, workerId) => {
      qc.invalidateQueries({ queryKey: ['workers'] })
      if (workerId) {
        qc.removeQueries({ queryKey: ['workers', workerId] })
      }
    },
  })
}

export function useUpdateWorker(workerId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: UpdateWorkerInput) => {
      const { data } = await api.patch(`/workers/${workerId}`, input)
      return data as Worker
    },
    onMutate: async (input) => {
      await qc.cancelQueries({ queryKey: ['workers'] })
      await qc.cancelQueries({ queryKey: ['workers', workerId] })
      const previousRow = qc.getQueryData<Worker>(['workers', workerId])
      const previousList = qc.getQueryData<Worker[]>(['workers'])
      if (previousRow) {
        qc.setQueryData<Worker>(['workers', workerId], {
          ...previousRow,
          ...input,
          user: previousRow.user,
        })
      }
      if (previousList?.length) {
        qc.setQueryData<Worker[]>(
          ['workers'],
          previousList.map((w) =>
            w.id === workerId ? { ...w, ...input, user: w.user } : w,
          ),
        )
      }
      return { previousRow, previousList }
    },
    onError: (_e, _v, ctx) => {
      if (ctx?.previousRow) qc.setQueryData(['workers', workerId], ctx.previousRow)
      if (ctx?.previousList) qc.setQueryData(['workers'], ctx.previousList)
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['workers'] })
      qc.invalidateQueries({ queryKey: ['workers', workerId] })
      qc.invalidateQueries({ queryKey: ['candidates'] })
    },
  })
}
