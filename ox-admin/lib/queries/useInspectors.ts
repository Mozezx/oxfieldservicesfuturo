import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'

export type Inspector = {
  id: string
  name: string
  email: string
  phone: string | null
  role: string
  createdAt: string
  avatarUrl: string | null
}

type CreateInspectorInput = {
  name: string
  email: string
  password: string
  phone?: string
}

export function useInspectors() {
  return useQuery({
    queryKey: ['inspectors'],
    queryFn: async () => {
      const { data } = await api.get<Inspector[]>('/admin/inspectors')
      return data
    },
  })
}

export function useCreateInspector() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: CreateInspectorInput) => {
      const { data } = await api.post<{ user: Inspector; isNew: true }>('/admin/inspectors', input)
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['inspectors'] })
    },
  })
}

export function useDeleteInspector() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (inspectorId: string) => {
      const { data } = await api.delete<{ deleted: true }>(`/admin/inspectors/${inspectorId}`)
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['inspectors'] })
    },
  })
}
