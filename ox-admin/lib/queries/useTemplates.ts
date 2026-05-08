import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export type TemplateChecklistItem = {
  label: string
  requiresPhoto?: boolean
  order?: number
}

export type PhaseTemplateRow = {
  id: string
  name: string
  order: number
  description: string | null
  checklist: unknown
}

export type ProjectTemplateRow = {
  id: string
  name: string
  description: string | null
  category: string | null
  isActive: boolean
  organizationId: string
  createdAt: string
  phaseTemplates: PhaseTemplateRow[]
}

export type CreateTemplatePayload = {
  name: string
  description?: string
  category?: string
  phases: {
    name: string
    order: number
    description?: string
    checklist?: TemplateChecklistItem[]
  }[]
}

export type UpdateTemplatePayload = {
  name?: string
  description?: string
  category?: string
  phases?: CreateTemplatePayload['phases']
}

export function useTemplatesList(opts?: { manage?: boolean }) {
  const manage = opts?.manage ?? false
  return useQuery({
    queryKey: ['templates', manage ? 'manage' : 'active'],
    queryFn: async () => {
      const params = manage ? { manage: 'true' } : undefined
      const { data } = await api.get<ProjectTemplateRow[]>('/templates', { params })
      return data
    },
  })
}

export function useTemplate(id: string | null) {
  return useQuery({
    queryKey: ['templates', id],
    queryFn: async () => {
      const { data } = await api.get<ProjectTemplateRow>(`/templates/${id}`)
      return data
    },
    enabled: !!id,
  })
}

export function useCreateTemplate() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: CreateTemplatePayload) => {
      const { data } = await api.post<ProjectTemplateRow>('/templates', payload)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['templates'] })
    },
  })
}

export function useUpdateTemplate() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async ({ id, payload }: { id: string; payload: UpdateTemplatePayload }) => {
      const { data } = await api.put<ProjectTemplateRow>(`/templates/${id}`, payload)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['templates'] })
    },
  })
}

export function useDeactivateTemplate() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      await api.delete(`/templates/${id}`)
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['templates'] })
    },
  })
}
