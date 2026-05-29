import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export type RequisitionStatus =
  | 'PENDING_APPROVAL'
  | 'APPROVED'
  | 'REJECTED'
  | 'DELIVERED'

export interface RequisitionItem {
  id: string
  productCode: string | null
  productName: string
  quantity: number
  unitPrice: number
  lineTotal: number
}

export interface ToolRequisition {
  id: string
  status: RequisitionStatus
  notes: string | null
  reviewedAt: string | null
  createdAt: string
  updatedAt: string
  worker: {
    id: string
    user: { id: string; name: string; email: string; avatarUrl: string | null }
  }
  reviewedBy: { id: string; name: string } | null
  items: RequisitionItem[]
}

export interface RequisitionsPage {
  items: ToolRequisition[]
  total: number
  page: number
  limit: number
}

function reqKey(status?: string) {
  return ['tool-requisitions', status ?? 'all']
}

export function useToolRequisitions(status?: string) {
  return useQuery<RequisitionsPage>({
    queryKey: reqKey(status),
    queryFn: async () => {
      const params = new URLSearchParams()
      if (status) params.set('status', status)
      const res = await api.get(`/tools/requisitions/admin?${params}`)
      return res.data
    },
  })
}

export function useReviewRequisition() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async ({
      id,
      status,
      notes,
    }: {
      id: string
      status: 'APPROVED' | 'REJECTED'
      notes?: string
    }) => {
      const res = await api.patch(`/tools/requisitions/${id}/review`, { status, notes })
      return res.data as ToolRequisition
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tool-requisitions'] })
    },
  })
}

export function useMarkDelivered() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      const res = await api.patch(`/tools/requisitions/${id}/delivered`)
      return res.data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tool-requisitions'] })
    },
  })
}
