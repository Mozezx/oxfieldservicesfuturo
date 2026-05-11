'use client'

import { useQueryClient, type QueryClient } from '@tanstack/react-query'
import { useCallback } from 'react'
import api from '@/lib/api'
import { fetchInvoiceStats, fetchInvoicesList } from '@/lib/queries/useInvoices'
import { fetchNotificationsListPage } from '@/lib/queries/useNotifications'
import { fetchProjectsList } from '@/lib/queries/useProjects'
import { fetchWorkersList } from '@/lib/queries/useWorkers'

const PREFETCH_STALE_MS = 60_000

function normalizePath(href: string): string {
  const t = href.replace(/\/$/, '') || '/'
  return t
}

export async function prefetchForDashboardPath(
  qc: QueryClient,
  path: string,
): Promise<void> {
  const base = normalizePath(path)
  const opt = { staleTime: PREFETCH_STALE_MS } as const

  switch (base) {
    case '/':
      await Promise.all([
        qc.prefetchQuery({
          queryKey: ['projects', undefined],
          queryFn: () => fetchProjectsList(undefined),
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['workers'],
          queryFn: fetchWorkersList,
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['invoice-stats'],
          queryFn: fetchInvoiceStats,
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['invoices'],
          queryFn: fetchInvoicesList,
          ...opt,
        }),
      ])
      break
    case '/capture':
      await qc.prefetchQuery({
        queryKey: ['capture', 'recent'],
        queryFn: async () => {
          const { data } = await api.get<unknown[]>('/capture/recent')
          return Array.isArray(data) ? data : []
        },
        ...opt,
      })
      break
    case '/projects':
    case '/matching':
      await qc.prefetchQuery({
        queryKey: ['projects', undefined],
        queryFn: () => fetchProjectsList(undefined),
        ...opt,
      })
      break
    case '/feed':
      await qc.prefetchQuery({
        queryKey: ['notifications', 'list'],
        queryFn: fetchNotificationsListPage,
        ...opt,
      })
      break
    case '/workers':
      await qc.prefetchQuery({
        queryKey: ['workers'],
        queryFn: fetchWorkersList,
        ...opt,
      })
      break
    case '/crews': {
      const { data } = await api.get('/crews')
      const rows = Array.isArray(data) ? data : []
      await qc.prefetchQuery({
        queryKey: ['crews'],
        queryFn: async () => rows,
        ...opt,
      })
      break
    }
    case '/map': {
      const { data } = await api.get('/workers/locations')
      const rows = Array.isArray(data) ? data : []
      await qc.prefetchQuery({
        queryKey: ['workers', 'locations', undefined],
        queryFn: async () => rows,
        ...opt,
      })
      break
    }
    case '/invoices':
      await Promise.all([
        qc.prefetchQuery({
          queryKey: ['invoices'],
          queryFn: fetchInvoicesList,
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['invoice-stats'],
          queryFn: fetchInvoiceStats,
          ...opt,
        }),
      ])
      break
    case '/payments': {
      const { data: pay } = await api.get('/payments')
      const { data: stats } = await api.get('/payments/stats')
      const list = Array.isArray(pay) ? pay : (pay as { data?: unknown })?.data ?? (pay as { items?: unknown })?.items ?? []
      await Promise.all([
        qc.prefetchQuery({
          queryKey: ['payments'],
          queryFn: async () => list,
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['payment-stats'],
          queryFn: async () => stats,
          ...opt,
        }),
      ])
      break
    }
    case '/tools':
      await Promise.all([
        qc.prefetchQuery({
          queryKey: ['toolCategories'],
          queryFn: async () => {
            const { data } = await api.get('/tools/categories')
            return data
          },
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['tools', 'all'],
          queryFn: async () => {
            const { data } = await api.get('/tools')
            return data
          },
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['toolCheckouts'],
          queryFn: async () => {
            const { data } = await api.get('/tools/checkouts')
            return data
          },
          ...opt,
        }),
      ])
      break
    case '/templates':
      await qc.prefetchQuery({
        queryKey: ['templates', 'active'],
        queryFn: async () => {
          const { data } = await api.get('/templates')
          return data
        },
        ...opt,
      })
      break
    case '/settings/webhooks': {
      const { data } = await api.get('/webhooks')
      const rows = Array.isArray(data) ? data : (data as { data?: unknown[] })?.data ?? (data as { items?: unknown[] })?.items ?? []
      await qc.prefetchQuery({
        queryKey: ['webhooks'],
        queryFn: async () => rows,
        ...opt,
      })
      break
    }
    case '/skills':
      await qc.prefetchQuery({
        queryKey: ['skills'],
        queryFn: async () => {
          const { data } = await api.get('/skills')
          return data
        },
        ...opt,
      })
      break
    case '/notifications':
      await Promise.all([
        qc.prefetchQuery({
          queryKey: ['notifications', 'list'],
          queryFn: fetchNotificationsListPage,
          ...opt,
        }),
        qc.prefetchQuery({
          queryKey: ['notifications', 'unread-count'],
          queryFn: async () => {
            const { data } = await api.get<{ count: number }>('/notifications/unread-count')
            return data.count
          },
          ...opt,
        }),
      ])
      break
    default:
      break
  }
}

export function usePrefetchDashboardNav() {
  const qc = useQueryClient()
  return useCallback(
    (href: string) => {
      void prefetchForDashboardPath(qc, href)
    },
    [qc],
  )
}
