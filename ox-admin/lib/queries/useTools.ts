import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface ToolCategory {
  id: string
  name: string
  createdAt: string
}

export interface ToolUserBrief {
  id: string
  name: string
  email: string
}

export interface ToolCheckoutBrief {
  id: string
  workerId: string
  status: string
  worker: { user: ToolUserBrief }
}

export interface Tool {
  id: string
  name: string
  description?: string | null
  brand?: string | null
  productCode?: string | null
  price?: number | string | null
  stock?: number
  active?: boolean
  imageUrl?: string | null
  categoryId: string
  createdAt: string
  category: ToolCategory
  checkouts: ToolCheckoutBrief[]
}

export type ToolCatalogFilters = {
  categoryId?: string
  search?: string
  active?: boolean
  catalog?: boolean
}

export function parseToolPrice(price: Tool['price']): number | null {
  if (price == null || price === '') return null
  const n = typeof price === 'number' ? price : Number(price)
  return Number.isFinite(n) ? n : null
}

export function formatToolPrice(price: Tool['price'], locale = 'pt-PT'): string {
  const n = parseToolPrice(price)
  if (n == null) return '—'
  return new Intl.NumberFormat(locale, { style: 'currency', currency: 'EUR' }).format(n)
}

export interface ToolCheckoutActive {
  id: string
  toolId: string
  workerId: string
  checkedOutAt: string
  returnRequestedAt?: string | null
  returnedAt?: string | null
  status: string
  tool: Tool & { category: ToolCategory }
  worker: { user: ToolUserBrief }
}

export interface ToolCheckoutHistory {
  id: string
  toolId: string
  workerId: string
  checkedOutAt: string
  returnedAt?: string | null
  status: string
  worker: { user: ToolUserBrief }
}

export function useToolCategories() {
  return useQuery({
    queryKey: ['toolCategories'],
    queryFn: async () => {
      const { data } = await api.get<ToolCategory[]>('/tools/categories')
      return data
    },
  })
}

export function useCreateCategory() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (body: { name: string }) => api.post('/tools/categories', body),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['toolCategories'] })
    },
  })
}

export function useUpdateCategory() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, name }: { id: string; name: string }) =>
      api.patch(`/tools/categories/${id}`, { name }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['toolCategories'] })
    },
  })
}

export function useDeleteCategory() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => api.delete(`/tools/categories/${id}`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['toolCategories'] })
      qc.invalidateQueries({ queryKey: ['tools'] })
    },
  })
}

export function useTools(filters?: ToolCatalogFilters) {
  return useQuery({
    queryKey: ['tools', filters ?? 'all'],
    queryFn: async () => {
      const params: Record<string, string> = {}
      if (filters?.categoryId) params.categoryId = filters.categoryId
      if (filters?.search) params.search = filters.search
      if (filters?.active === true) params.active = 'true'
      if (filters?.active === false) params.active = 'false'
      if (filters?.catalog) params.catalog = 'true'
      const { data } = await api.get<Tool[]>('/tools', { params })
      return data
    },
  })
}

export function useTool(id: string) {
  return useQuery({
    queryKey: ['tools', id],
    queryFn: async () => {
      const { data } = await api.get<Tool>(`/tools/${id}`)
      return data
    },
    enabled: !!id,
  })
}

export function useCreateTool() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: {
      name: string
      categoryId: string
      description?: string
      brand?: string
      productCode?: string
      price?: number
      stock?: number
      active?: boolean
      image?: File | null
    }) => {
      const fd = new FormData()
      fd.append('name', payload.name)
      fd.append('categoryId', payload.categoryId)
      if (payload.description) fd.append('description', payload.description)
      if (payload.brand) fd.append('brand', payload.brand)
      if (payload.productCode) fd.append('productCode', payload.productCode)
      if (payload.price !== undefined) fd.append('price', String(payload.price))
      if (payload.stock !== undefined) fd.append('stock', String(payload.stock))
      if (payload.active !== undefined) fd.append('active', payload.active ? 'true' : 'false')
      if (payload.image) fd.append('image', payload.image)
      const { data } = await api.post<Tool>('/tools', fd)
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tools'] })
    },
  })
}

export function useUpdateTool() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: {
      id: string
      name?: string
      categoryId?: string
      description?: string
      brand?: string
      productCode?: string
      price?: number
      stock?: number
      active?: boolean
      image?: File | null
    }) => {
      const fd = new FormData()
      if (payload.name !== undefined) fd.append('name', payload.name)
      if (payload.categoryId !== undefined) fd.append('categoryId', payload.categoryId)
      if (payload.description !== undefined) fd.append('description', payload.description)
      if (payload.brand !== undefined) fd.append('brand', payload.brand)
      if (payload.productCode !== undefined) fd.append('productCode', payload.productCode)
      if (payload.price !== undefined) fd.append('price', String(payload.price))
      if (payload.stock !== undefined) fd.append('stock', String(payload.stock))
      if (payload.active !== undefined) fd.append('active', payload.active ? 'true' : 'false')
      if (payload.image) fd.append('image', payload.image)
      const { data } = await api.patch<Tool>(`/tools/${payload.id}`, fd)
      return data
    },
    onSuccess: (_d, v) => {
      qc.invalidateQueries({ queryKey: ['tools'] })
      qc.invalidateQueries({ queryKey: ['tools', v.id] })
    },
  })
}

export function useDeleteTool() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => api.delete(`/tools/${id}`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tools'] })
      qc.invalidateQueries({ queryKey: ['toolCheckouts'] })
    },
  })
}

export function useToolCheckouts() {
  return useQuery({
    queryKey: ['toolCheckouts'],
    queryFn: async () => {
      const { data } = await api.get<ToolCheckoutActive[]>('/tools/checkouts')
      return data
    },
  })
}

export function useToolCheckoutHistory(toolId: string) {
  return useQuery({
    queryKey: ['tools', toolId, 'checkouts'],
    queryFn: async () => {
      const { data } = await api.get<ToolCheckoutHistory[]>(`/tools/${toolId}/checkouts`)
      return data
    },
    enabled: !!toolId,
  })
}

export function useConfirmReturnCheckout() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (checkoutId: string) =>
      api.patch(`/tools/checkouts/${checkoutId}/confirm-return`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['toolCheckouts'] })
      qc.invalidateQueries({ queryKey: ['tools'] })
    },
  })
}

export function useForceReturnCheckout() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (checkoutId: string) =>
      api.patch(`/tools/checkouts/${checkoutId}/force-return`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['toolCheckouts'] })
      qc.invalidateQueries({ queryKey: ['tools'] })
    },
  })
}
