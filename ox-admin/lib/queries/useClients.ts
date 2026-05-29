import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface ClientLookup {
  id: string
  name: string
  email: string
  phone?: string | null
  role: string
  isNew: boolean
  unregistered?: boolean
}

export type Client = {
  id: string
  name: string
  email: string
  phone: string | null
  role: string
  createdAt: string
  avatarUrl: string | null
  registered: boolean
  isPlaceholderEmail: boolean
  _count: { projects: number }
}

type CreateClientInput = {
  email?: string
  name?: string
  phone?: string
  unregistered?: boolean
}

export function useClients() {
  return useQuery({
    queryKey: ['clients'],
    queryFn: async () => {
      const { data } = await api.get<Client[]>('/admin/clients')
      return data
    },
  })
}

export function useLookupOrCreateClient() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: CreateClientInput) => {
      const { data: res } = await api.post<ClientLookup>(
        '/admin/clients/lookup-or-create',
        input,
      )
      return res
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['clients'] })
    },
  })
}
