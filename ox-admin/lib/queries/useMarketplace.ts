import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface Supplier {
  id: string
  companyName: string
  email: string
  phone?: string
  city?: string
  vatNumber?: string
  logo?: string
  status: 'PENDING' | 'APPROVED' | 'REJECTED' | 'SUSPENDED'
  commissionPct: number
  stripeOnboarded: boolean
  createdAt: string
  _count?: { materials: number; orders: number }
}

export interface MarketplaceOrder {
  id: string
  clientId: string
  status: string
  subtotal: number
  commissionAmt: number
  supplierReceives: number
  total: number
  createdAt: string
  supplier: { id: string; companyName: string }
  items: Array<{ id: string; name: string; quantity: number; unitPrice: number; total: number }>
}

export function useSuppliers(status?: string) {
  return useQuery({
    queryKey: ['marketplace-suppliers', status],
    queryFn: async () => {
      const { data } = await api.get('/workhub/suppliers', { params: status ? { status } : {} })
      return data as { items: Supplier[]; total: number }
    },
  })
}

export function useApproveSupplier() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => api.post(`/workhub/suppliers/${id}/approve`),
    onSettled: () => qc.invalidateQueries({ queryKey: ['marketplace-suppliers'] }),
  })
}

export function useRejectSupplier() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => api.post(`/workhub/suppliers/${id}/reject`),
    onSettled: () => qc.invalidateQueries({ queryKey: ['marketplace-suppliers'] }),
  })
}

export function useMarketplaceOrders(status?: string) {
  return useQuery({
    queryKey: ['marketplace-orders', status],
    queryFn: async () => {
      const { data } = await api.get('/workhub/orders/admin', { params: status ? { status } : {} })
      return data as { items: MarketplaceOrder[]; total: number }
    },
  })
}

export function useMarketplaceMaterials(supplierId?: string) {
  return useQuery({
    queryKey: ['marketplace-materials', supplierId],
    queryFn: async () => {
      const params: Record<string, string> = { limit: '50' }
      if (supplierId) params.supplierId = supplierId
      const { data } = await api.get('/workhub/materials', { params })
      return data as { items: any[]; total: number }
    },
  })
}
