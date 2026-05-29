'use client'

import { useEffect } from 'react'
import { useQueryClient, type QueryClient } from '@tanstack/react-query'
import type { RealtimeChannel, SupabaseClient } from '@supabase/supabase-js'
import { createClient, isSupabaseBrowserConfigured } from '@/lib/supabase/client'

/**
 * Supabase Realtime (postgres_changes) para detalhe de projeto — status/scalars via UPDATE em `Project`;
 * alterações em fases invalidam o detalhe para recarregar árvore completa.
 *
 * Requer publication/replicação das tabelas `Project` e `ProjectPhase` no projeto Supabase.
 */
type SubscriptionEntry = {
  refCount: number
  channel: RealtimeChannel
  supabase: SupabaseClient
}

const subscriptions = new Map<string, SubscriptionEntry>()

function channelName(projectId: string) {
  return `admin-project-pg:${projectId}`
}

function removeStaleChannel(supabase: SupabaseClient, projectId: string) {
  const topic = `realtime:${channelName(projectId)}`
  for (const ch of supabase.getChannels()) {
    if (ch.topic === topic) {
      void supabase.removeChannel(ch)
    }
  }
}

function subscribeProjectChannel(
  supabase: SupabaseClient,
  projectId: string,
  queryClient: QueryClient,
): RealtimeChannel {
  return supabase
    .channel(channelName(projectId))
    .on(
      'postgres_changes',
      {
        event: 'UPDATE',
        schema: 'public',
        table: 'Project',
        filter: `id=eq.${projectId}`,
      },
      (payload) => {
        queryClient.setQueryData<unknown>(['projects', projectId], (old: unknown) => {
          if (!old || typeof old !== 'object') return old
          const row = payload.new as Record<string, unknown>
          const prev = old as Record<string, unknown>
          return {
            ...prev,
            ...(typeof row.status === 'string' ? { status: row.status } : {}),
            ...(typeof row.title === 'string' ? { title: row.title } : {}),
            ...(row.budget != null ? { budget: Number(row.budget) } : {}),
            ...(typeof row.location === 'string' ? { location: row.location } : {}),
            ...(row.deadline != null
              ? {
                  deadline:
                    typeof row.deadline === 'string'
                      ? row.deadline
                      : (row.deadline as Date)?.toISOString?.() ?? null,
                }
              : {}),
            ...(row.workerVisibleLabelIds !== undefined
              ? { workerVisibleLabelIds: row.workerVisibleLabelIds }
              : {}),
            ...(typeof row.publicPortalEmail === 'string' || row.publicPortalEmail === null
              ? { publicPortalEmail: row.publicPortalEmail }
              : {}),
            ...(typeof row.publicPortalName === 'string' || row.publicPortalName === null
              ? { publicPortalName: row.publicPortalName }
              : {}),
            ...(row.publicPortalIdentifiedAt != null
              ? {
                  publicPortalIdentifiedAt:
                    typeof row.publicPortalIdentifiedAt === 'string'
                      ? row.publicPortalIdentifiedAt
                      : String(row.publicPortalIdentifiedAt),
                }
              : {}),
          }
        })
      },
    )
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'ProjectPhase',
        filter: `projectId=eq.${projectId}`,
      },
      () => {
        void queryClient.invalidateQueries({ queryKey: ['projects', projectId] })
      },
    )
    .subscribe()
}

export function useAdminProjectPostgresRealtime(projectId: string | undefined) {
  const queryClient = useQueryClient()

  useEffect(() => {
    if (!projectId?.trim() || !isSupabaseBrowserConfigured()) return

    let supabase: SupabaseClient
    try {
      supabase = createClient()
    } catch {
      return
    }

    const key = projectId.trim()
    const existing = subscriptions.get(key)

    if (existing) {
      existing.refCount += 1
    } else {
      removeStaleChannel(supabase, key)
      const channel = subscribeProjectChannel(supabase, key, queryClient)
      subscriptions.set(key, { refCount: 1, channel, supabase })
    }

    return () => {
      const entry = subscriptions.get(key)
      if (!entry) return
      entry.refCount -= 1
      if (entry.refCount <= 0) {
        void entry.supabase.removeChannel(entry.channel)
        subscriptions.delete(key)
      }
    }
  }, [projectId, queryClient])
}
