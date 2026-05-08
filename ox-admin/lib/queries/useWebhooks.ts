import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export const WEBHOOK_EVENTS = [
  'project.created',
  'project.completed',
  'phase.evidence_uploaded',
  'payment.released',
] as const

export type WebhookEvent = (typeof WEBHOOK_EVENTS)[number]

export interface WebhookItem {
  id: string
  url: string
  events: WebhookEvent[]
  active?: boolean
  createdAt?: string
}

export interface CreateWebhookPayload {
  url: string
  secret: string
  events: WebhookEvent[]
}

export interface WebhookTestResult {
  success: boolean
  statusCode?: number
  latencyMs?: number
  message?: string
}

export function useWebhooks() {
  return useQuery({
    queryKey: ['webhooks'],
    queryFn: async () => {
      const { data } = await api.get('/webhooks')
      return (Array.isArray(data) ? data : data?.data ?? data?.items ?? []) as WebhookItem[]
    },
  })
}

export function useCreateWebhook() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: CreateWebhookPayload) => {
      const { data } = await api.post('/webhooks', payload)
      return data as WebhookItem
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['webhooks'] })
    },
  })
}

export function useDeleteWebhook() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      await api.delete(`/webhooks/${id}`)
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['webhooks'] })
    },
  })
}

export function useTestWebhook() {
  return useMutation({
    mutationFn: async (id: string) => {
      const { data } = await api.post(`/webhooks/${id}/test`)
      return data as WebhookTestResult
    },
  })
}
