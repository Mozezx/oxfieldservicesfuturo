import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface GalleryLink {
  id: string
  token: string
  url: string
  views?: number
  createdAt: string
  expiresAt?: string | null
  revokedAt?: string | null
  status?: 'active' | 'revoked' | 'expired'
}

export function useProjectGalleryLinks(projectId: string) {
  return useQuery({
    queryKey: ['gallery-links', projectId],
    queryFn: async () => {
      const { data } = await api.get(`/projects/${projectId}/gallery-links`)
      return (Array.isArray(data) ? data : data?.data ?? data?.items ?? []) as GalleryLink[]
    },
    enabled: !!projectId,
  })
}

export function useCreateGalleryLink(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (expiresAt?: string | null) => {
      const body = expiresAt ? { expiresAt } : {}
      const { data } = await api.post(`/projects/${projectId}/gallery-links`, body)
      return data as GalleryLink
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['gallery-links', projectId] })
    },
  })
}

export function useRevokeGalleryLink(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (linkId: string) => {
      await api.delete(`/gallery-links/${linkId}`)
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['gallery-links', projectId] })
    },
  })
}
