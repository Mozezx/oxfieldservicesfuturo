'use client'

import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export type FeedbackStatus = 'open' | 'planned' | 'done' | 'dismissed'

export interface FeedbackItem {
  id: string
  theme: string
  note: string
  status: FeedbackStatus
  pageUrl: string | null
  elementSelector: string | null
  elementLabel: string | null
  screenshotUrl: string | null
  annotationUrl: string | null
  createdAt: string
  user?: { id: string; name: string; avatarUrl: string | null } | null
}

export interface CreateFeedbackInput {
  note: string
  theme?: string
  pageUrl?: string
  elementSelector?: string
  elementLabel?: string
  screenshot?: Blob | null
  annotation?: Blob | null
}

const FEEDBACK_KEY = ['feedback']

/** Cria feedback (multipart: nota + contexto + print/desenho opcionais). */
export function useCreateFeedback() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: async (input: CreateFeedbackInput) => {
      const form = new FormData()
      form.append('note', input.note)
      if (input.theme) form.append('theme', input.theme)
      if (input.pageUrl) form.append('pageUrl', input.pageUrl)
      if (input.elementSelector) form.append('elementSelector', input.elementSelector)
      if (input.elementLabel) form.append('elementLabel', input.elementLabel)
      if (input.screenshot) form.append('screenshot', input.screenshot, 'screenshot.png')
      if (input.annotation) form.append('annotation', input.annotation, 'annotation.png')
      const { data } = await api.post<FeedbackItem>('/admin/feedback', form, {
        timeout: 60_000,
      })
      return data
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: FEEDBACK_KEY }),
  })
}

/** Lista o feedback (por tema, cronológico) com filtros opcionais. */
export function useFeedbackList(filters?: { theme?: string; status?: FeedbackStatus }) {
  return useQuery<FeedbackItem[]>({
    queryKey: [...FEEDBACK_KEY, filters ?? {}],
    queryFn: async () => {
      const { data } = await api.get<FeedbackItem[]>('/admin/feedback', {
        params: filters,
      })
      return data
    },
  })
}

export function useUpdateFeedback() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: async ({
      id,
      ...patch
    }: {
      id: string
      theme?: string
      status?: FeedbackStatus
      note?: string
    }) => {
      const { data } = await api.patch<FeedbackItem>(`/admin/feedback/${id}`, patch)
      return data
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: FEEDBACK_KEY }),
  })
}

export function useDeleteFeedback() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      await api.delete(`/admin/feedback/${id}`)
      return id
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: FEEDBACK_KEY }),
  })
}
