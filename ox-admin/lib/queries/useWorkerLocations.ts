import { useQuery } from '@tanstack/react-query'
import api from '../api'

export interface WorkerLocationItem {
  id: string
  available: boolean
  rating: number
  activeExecution?: {
    phaseName: string
    projectId: string
    projectTitle: string
  } | null
  user: {
    id: string
    name: string
    email: string
    avatarUrl?: string | null
  }
  location: {
    latitude: number
    longitude: number
    accuracy?: number | null
    capturedAt: string
    updatedAt: string
  } | null
}

export function useWorkerLocations(params?: { available?: boolean; recentMinutes?: number }) {
  return useQuery({
    queryKey: ['workers', 'locations', params],
    queryFn: async () => {
      const { data } = await api.get('/workers/locations', { params })
      return (Array.isArray(data) ? data : []) as WorkerLocationItem[]
    },
  })
}
