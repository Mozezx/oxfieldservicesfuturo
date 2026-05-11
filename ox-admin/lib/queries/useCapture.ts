import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import axios from 'axios'
import api from '../api'

export type CaptureCategory =
  | 'Ideia'
  | 'Oportunidade'
  | 'Sistema'
  | 'Tarefa'
  | 'Futuro'
  | 'Preocupação'

export interface CaptureItemRow {
  id: string
  content: string
  category: string
  createdAt?: string
}

export interface ProcessCaptureResponse {
  items: Array<{ id: string; content: string; category: string }>
}

export function useCaptureRecent(options?: { enabled?: boolean }) {
  return useQuery({
    queryKey: ['capture', 'recent'],
    queryFn: async () => {
      const { data } = await api.get<CaptureItemRow[]>('/capture/recent')
      return Array.isArray(data) ? data : []
    },
    enabled: options?.enabled ?? true,
  })
}

export function useProcessCapture() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (text: string) => {
      const { data } = await api.post<ProcessCaptureResponse>(
        '/capture/process',
        { text },
        { timeout: 120_000 },
      )
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['capture', 'recent'] })
    },
  })
}

export function useDeleteCaptureItem() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      const { data } = await api.delete(`/capture/${id}`)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['capture', 'recent'] })
    },
  })
}

export function captureErrorMessage(err: unknown, fallback: string): string {
  if (axios.isAxiosError(err)) {
    const d = err.response?.data as { message?: string | string[] } | undefined
    const m = d?.message
    if (Array.isArray(m) && m.length) return m.join(', ')
    if (typeof m === 'string' && m.trim()) return m.trim()
  }
  return fallback
}
