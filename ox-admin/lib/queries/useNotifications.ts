'use client'

import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import api from '@/lib/api'

export function useUnreadNotificationsCount() {
  return useQuery({
    queryKey: ['notifications', 'unread-count'],
    queryFn: async () => {
      const { data } = await api.get<{ count: number }>('/notifications/unread-count')
      return data.count
    },
    refetchInterval: 60_000,
  })
}

export type NotificationRow = {
  id: string
  type: string
  title: string
  body: string
  entityType: string | null
  entityId: string | null
  data?: Record<string, unknown> | null
  organizationId?: string | null
  readAt: string | null
  createdAt: string
}

export async function fetchNotificationsListPage() {
  const { data } = await api.get<{
    items: NotificationRow[]
    nextCursor: string | null
  }>('/notifications', { params: { limit: 50 } })
  return data
}

export function useNotificationsList() {
  return useQuery({
    queryKey: ['notifications', 'list'],
    queryFn: fetchNotificationsListPage,
  })
}

export function useMarkNotificationRead() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      await api.patch(`/notifications/${id}/read`)
    },
    onMutate: async (id) => {
      await qc.cancelQueries({ queryKey: ['notifications'] })
      const prevList = qc.getQueryData<{
        items: NotificationRow[]
        nextCursor: string | null
      }>(['notifications', 'list'])
      const prevUnread = qc.getQueryData<number>(['notifications', 'unread-count'])
      const readIso = new Date().toISOString()
      if (prevList) {
        qc.setQueryData(['notifications', 'list'], {
          ...prevList,
          items: prevList.items.map((n) =>
            n.id === id ? { ...n, readAt: readIso } : n,
          ),
        })
      }
      if (typeof prevUnread === 'number') {
        qc.setQueryData(['notifications', 'unread-count'], Math.max(0, prevUnread - 1))
      }
      return { prevList, prevUnread }
    },
    onError: (_e, _id, ctx) => {
      if (ctx?.prevList) qc.setQueryData(['notifications', 'list'], ctx.prevList)
      if (ctx?.prevUnread !== undefined) {
        qc.setQueryData(['notifications', 'unread-count'], ctx.prevUnread)
      }
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['notifications'] })
    },
  })
}

export function useMarkAllNotificationsRead() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async () => {
      await api.patch('/notifications/read-all')
    },
    onMutate: async () => {
      await qc.cancelQueries({ queryKey: ['notifications'] })
      const prevList = qc.getQueryData<{
        items: NotificationRow[]
        nextCursor: string | null
      }>(['notifications', 'list'])
      const prevUnread = qc.getQueryData<number>(['notifications', 'unread-count'])
      const readIso = new Date().toISOString()
      if (prevList) {
        qc.setQueryData(['notifications', 'list'], {
          ...prevList,
          items: prevList.items.map((n) => ({ ...n, readAt: n.readAt ?? readIso })),
        })
      }
      qc.setQueryData(['notifications', 'unread-count'], 0)
      return { prevList, prevUnread }
    },
    onError: (_e, _v, ctx) => {
      if (ctx?.prevList) qc.setQueryData(['notifications', 'list'], ctx.prevList)
      if (ctx?.prevUnread !== undefined) {
        qc.setQueryData(['notifications', 'unread-count'], ctx.prevUnread)
      }
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['notifications'] })
    },
  })
}
