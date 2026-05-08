'use client'

import { useEffect } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { createClient, isSupabaseBrowserConfigured } from '@/lib/supabase/client'

/**
 * Supabase Realtime (postgres_changes) para detalhe de projeto — status/scalars via UPDATE em `Project`;
 * alterações em fases invalidam o detalhe para recarregar árvore completa.
 *
 * Requer publication/replicação das tabelas `Project` e `ProjectPhase` no projeto Supabase.
 */
export function useAdminProjectPostgresRealtime(projectId: string | undefined) {
  const queryClient = useQueryClient()

  useEffect(() => {
    if (!projectId?.trim() || !isSupabaseBrowserConfigured()) return

    let supabase: ReturnType<typeof createClient>
    try {
      supabase = createClient()
    } catch {
      return
    }

    const channel = supabase
      .channel(`admin-project-pg:${projectId}`)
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
              ...(typeof row.publicPortalEmail === 'string' ||
              row.publicPortalEmail === null
                ? { publicPortalEmail: row.publicPortalEmail }
                : {}),
              ...(typeof row.publicPortalName === 'string' ||
              row.publicPortalName === null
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

    return () => {
      void supabase.removeChannel(channel)
    }
  }, [projectId, queryClient])
}
