import {
  useMutation,
  useQuery,
  useQueryClient,
} from '@tanstack/react-query'
import api from '../api'

export type InvoiceStatus = 'draft' | 'sent' | 'paid' | 'cancelled' | 'overdue'

export type InvoiceFeeModel = 'PASS_THROUGH' | 'ABSORBED'

export interface InvoiceItemRow {
  id: string
  description: string
  quantity: number
  unitPrice: number
  total: number
}

export interface InvoiceListRow {
  id: string
  number: string
  projectId: string
  phaseId: string | null
  clientName: string
  clientEmail: string
  clientPhone: string | null
  clientNif: string | null
  clientAddress: string | null
  clientCountry: string
  clientIsBusiness: boolean
  vatValid: boolean | null
  vatValidatedAt: string | null
  vatValidationName: string | null
  status: InvoiceStatus
  subtotal: number
  feePercent: number
  feeAmount: number
  totalAmount: number
  feeModel: InvoiceFeeModel
  dueDate: string | null
  paidAt: string | null
  notes: string | null
  stripePaymentLinkUrl: string | null
  toconlineDocId: string | null
  toconlineDocNumber: string | null
  toconlineStatus: string | null
  toconlinePdfUrl: string | null
  createdAt: string
  project: { id: string; title: string }
  items: InvoiceItemRow[]
}

export interface InvoiceDetail extends InvoiceListRow {
  phase: { id: string; name: string; order: number } | null
  project: { id: string; title: string; status: string }
}

export interface CreateInvoicePayload {
  projectId: string
  phaseId?: string
  clientName: string
  clientEmail: string
  clientPhone?: string
  clientNif?: string
  clientAddress?: string
  clientCountry?: string
  clientIsBusiness?: boolean
  dueDate?: string
  notes?: string
  feePercent?: number
  feeModel?: InvoiceFeeModel
  items: { description: string; quantity: number; unitPrice: number }[]
}

export type UpdateInvoicePayload = Partial<CreateInvoicePayload>

export interface InvoiceStats {
  counts: Record<InvoiceStatus, number>
  paidThisMonthCount: number
  paidThisMonthTotal: number
  outstandingTotal: number
  awaitingPaymentTotal: number
  contractorTransferredTotal: number
  weeklyData: { week: string; paid: number; pending: number }[]
}

function mapInvoice(raw: Record<string, unknown>): InvoiceListRow {
  const num = (v: unknown) =>
    typeof v === 'number' ? v : Number(v ?? 0)
  const feeModelRaw = raw.feeModel
  const feeModel: InvoiceFeeModel =
    feeModelRaw === 'ABSORBED' ? 'ABSORBED' : 'PASS_THROUGH'
  return {
    ...(raw as unknown as InvoiceListRow),
    subtotal: num(raw.subtotal),
    feePercent: num(raw.feePercent),
    feeAmount: num(raw.feeAmount),
    totalAmount: num(raw.totalAmount),
    feeModel,
    clientNif: raw.clientNif != null ? String(raw.clientNif) : null,
    clientAddress: raw.clientAddress != null ? String(raw.clientAddress) : null,
    clientCountry:
      raw.clientCountry != null ? String(raw.clientCountry).toUpperCase() : 'PT',
    clientIsBusiness: raw.clientIsBusiness !== false,
    vatValid:
      raw.vatValid === true ? true : raw.vatValid === false ? false : null,
    vatValidatedAt:
      raw.vatValidatedAt != null ? String(raw.vatValidatedAt) : null,
    vatValidationName:
      raw.vatValidationName != null ? String(raw.vatValidationName) : null,
    toconlineDocId: raw.toconlineDocId != null ? String(raw.toconlineDocId) : null,
    toconlineDocNumber:
      raw.toconlineDocNumber != null ? String(raw.toconlineDocNumber) : null,
    toconlineStatus:
      raw.toconlineStatus != null ? String(raw.toconlineStatus) : null,
    toconlinePdfUrl:
      raw.toconlinePdfUrl != null ? String(raw.toconlinePdfUrl) : null,
    items: Array.isArray(raw.items)
      ? (raw.items as Record<string, unknown>[]).map((it) => ({
          id: String(it.id),
          description: String(it.description),
          quantity: num(it.quantity),
          unitPrice: num(it.unitPrice),
          total: num(it.total),
        }))
      : [],
  }
}

export async function fetchInvoicesList(): Promise<InvoiceListRow[]> {
  const { data } = await api.get('/invoices')
  const list = Array.isArray(data) ? data : []
  return list.map((row) => mapInvoice(row as Record<string, unknown>))
}

export function useInvoices() {
  return useQuery({
    queryKey: ['invoices'],
    queryFn: fetchInvoicesList,
  })
}

export function useInvoice(id: string) {
  return useQuery({
    queryKey: ['invoices', id],
    queryFn: async () => {
      const { data } = await api.get(`/invoices/${id}`)
      const raw = data as Record<string, unknown>
      const base = mapInvoice(raw)
      const proj = raw.project as { id: string; title: string; status?: string }
      return {
        ...base,
        phase: (raw.phase ?? null) as InvoiceDetail['phase'],
        project: {
          id: proj.id,
          title: proj.title,
          status: proj.status ?? '',
        },
      }
    },
    enabled: !!id,
  })
}

export async function fetchInvoiceStats(): Promise<InvoiceStats> {
  const { data } = await api.get('/invoices/stats')
  return data as InvoiceStats
}

export function useInvoiceStats() {
  return useQuery({
    queryKey: ['invoice-stats'],
    queryFn: fetchInvoiceStats,
  })
}

export function useCreateInvoice() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: CreateInvoicePayload) => {
      const { data } = await api.post<Record<string, unknown>>('/invoices', payload)
      return { id: String(data.id) }
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['invoices'] })
      qc.invalidateQueries({ queryKey: ['invoice-stats'] })
    },
  })
}

export function useUpdateInvoiceDraft() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async ({
      id,
      payload,
    }: {
      id: string
      payload: UpdateInvoicePayload
    }) => {
      const { data } = await api.patch(`/invoices/${id}`, payload)
      return data
    },
    onMutate: async ({ id, payload }) => {
      await qc.cancelQueries({ queryKey: ['invoices'] })
      const prevList = qc.getQueryData<InvoiceListRow[]>(['invoices'])
      const prevDetail = qc.getQueryData<InvoiceDetail>(['invoices', id])
      const mergeList = (row: InvoiceListRow): InvoiceListRow => ({
        ...row,
        ...(payload.projectId !== undefined ? { projectId: payload.projectId } : {}),
        ...(payload.phaseId !== undefined ? { phaseId: payload.phaseId } : {}),
        ...(payload.clientName !== undefined ? { clientName: payload.clientName } : {}),
        ...(payload.clientEmail !== undefined ? { clientEmail: payload.clientEmail } : {}),
        ...(payload.clientPhone !== undefined ? { clientPhone: payload.clientPhone } : {}),
        ...(payload.clientNif !== undefined ? { clientNif: payload.clientNif } : {}),
        ...(payload.clientAddress !== undefined
          ? { clientAddress: payload.clientAddress }
          : {}),
        ...(payload.dueDate !== undefined ? { dueDate: payload.dueDate } : {}),
        ...(payload.notes !== undefined ? { notes: payload.notes } : {}),
        ...(payload.feePercent !== undefined ? { feePercent: payload.feePercent } : {}),
        ...(payload.feeModel !== undefined ? { feeModel: payload.feeModel } : {}),
      })
      if (prevList) {
        qc.setQueryData<InvoiceListRow[]>(
          ['invoices'],
          prevList.map((r) => (r.id === id ? mergeList(r) : r)),
        )
      }
      if (prevDetail) {
        qc.setQueryData<InvoiceDetail>(['invoices', id], {
          ...prevDetail,
          ...(payload.projectId !== undefined ? { projectId: payload.projectId } : {}),
          ...(payload.phaseId !== undefined ? { phaseId: payload.phaseId } : {}),
          ...(payload.clientName !== undefined ? { clientName: payload.clientName } : {}),
          ...(payload.clientEmail !== undefined ? { clientEmail: payload.clientEmail } : {}),
          ...(payload.clientPhone !== undefined ? { clientPhone: payload.clientPhone } : {}),
          ...(payload.clientNif !== undefined ? { clientNif: payload.clientNif } : {}),
          ...(payload.clientAddress !== undefined
            ? { clientAddress: payload.clientAddress }
            : {}),
          ...(payload.dueDate !== undefined ? { dueDate: payload.dueDate } : {}),
          ...(payload.notes !== undefined ? { notes: payload.notes } : {}),
          ...(payload.feePercent !== undefined ? { feePercent: payload.feePercent } : {}),
          ...(payload.feeModel !== undefined ? { feeModel: payload.feeModel } : {}),
        })
      }
      return { prevList, prevDetail }
    },
    onError: (_e, { id }, ctx) => {
      if (ctx?.prevList) qc.setQueryData(['invoices'], ctx.prevList)
      if (ctx?.prevDetail) qc.setQueryData(['invoices', id], ctx.prevDetail)
    },
    onSettled: (_d, _e, { id }) => {
      qc.invalidateQueries({ queryKey: ['invoices'] })
      qc.invalidateQueries({ queryKey: ['invoices', id] })
      qc.invalidateQueries({ queryKey: ['invoice-stats'] })
    },
  })
}

export function useCommunicateInvoiceAt() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      const { data } = await api.post<{ ok: boolean; message: string }>(
        `/admin/invoices/${id}/communicate-at`,
      )
      return data
    },
    onSettled: (_d, _e, id) => {
      qc.invalidateQueries({ queryKey: ['invoices', id] })
      qc.invalidateQueries({ queryKey: ['invoices'] })
    },
  })
}

export function usePullInvoiceFiscalPdf() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      const { data } = await api.post<{
        ok: boolean
        message: string
        pdfUrl?: string
      }>(`/admin/invoices/${id}/fiscal-pdf`)
      return data
    },
    onSettled: (_d, _e, id) => {
      qc.invalidateQueries({ queryKey: ['invoices', id] })
      qc.invalidateQueries({ queryKey: ['invoices'] })
    },
  })
}

export function useSendInvoice() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async ({
      id,
      resendEmail,
    }: {
      id: string
      resendEmail?: boolean
    }) => {
      const { data } = await api.post(`/invoices/${id}/send`, {
        resendEmail: !!resendEmail,
      })
      return data as { url: string; publicToken: string }
    },
    onMutate: async ({ id }) => {
      await qc.cancelQueries({ queryKey: ['invoices'] })
      const prevList = qc.getQueryData<InvoiceListRow[]>(['invoices'])
      const prevDetail = qc.getQueryData<InvoiceDetail>(['invoices', id])
      const patch = { status: 'sent' as InvoiceStatus }
      if (prevList) {
        qc.setQueryData<InvoiceListRow[]>(
          ['invoices'],
          prevList.map((r) => (r.id === id ? { ...r, ...patch } : r)),
        )
      }
      if (prevDetail) {
        qc.setQueryData<InvoiceDetail>(['invoices', id], { ...prevDetail, ...patch })
      }
      return { prevList, prevDetail }
    },
    onError: (_e, { id }, ctx) => {
      if (ctx?.prevList) qc.setQueryData(['invoices'], ctx.prevList)
      if (ctx?.prevDetail) qc.setQueryData(['invoices', id], ctx.prevDetail)
    },
    onSettled: (_d, _e, { id }) => {
      qc.invalidateQueries({ queryKey: ['invoices'] })
      qc.invalidateQueries({ queryKey: ['invoices', id] })
      qc.invalidateQueries({ queryKey: ['invoice-stats'] })
    },
  })
}

export function useCancelInvoice() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      await api.post(`/invoices/${id}/cancel`)
    },
    onMutate: async (id) => {
      await qc.cancelQueries({ queryKey: ['invoices'] })
      const prevList = qc.getQueryData<InvoiceListRow[]>(['invoices'])
      const prevDetail = qc.getQueryData<InvoiceDetail>(['invoices', id])
      const patch = { status: 'cancelled' as InvoiceStatus }
      if (prevList) {
        qc.setQueryData<InvoiceListRow[]>(
          ['invoices'],
          prevList.map((r) => (r.id === id ? { ...r, ...patch } : r)),
        )
      }
      if (prevDetail) {
        qc.setQueryData<InvoiceDetail>(['invoices', id], { ...prevDetail, ...patch })
      }
      return { prevList, prevDetail }
    },
    onError: (e, id, ctx) => {
      if (ctx?.prevList) qc.setQueryData(['invoices'], ctx.prevList)
      if (ctx?.prevDetail) qc.setQueryData(['invoices', id], ctx.prevDetail)
    },
    onSettled: (_d, _e, id) => {
      qc.invalidateQueries({ queryKey: ['invoices'] })
      qc.invalidateQueries({ queryKey: ['invoices', id] })
      qc.invalidateQueries({ queryKey: ['invoice-stats'] })
    },
  })
}

export function useDeleteDraftInvoice() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (id: string) => {
      await api.delete(`/invoices/${id}`)
    },
    onMutate: async (id) => {
      await qc.cancelQueries({ queryKey: ['invoices'] })
      const prevList = qc.getQueryData<InvoiceListRow[]>(['invoices'])
      if (prevList) {
        qc.setQueryData<InvoiceListRow[]>(
          ['invoices'],
          prevList.filter((r) => r.id !== id),
        )
      }
      return { prevList }
    },
    onError: (_e, id, ctx) => {
      if (ctx?.prevList) qc.setQueryData(['invoices'], ctx.prevList)
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['invoices'] })
      qc.invalidateQueries({ queryKey: ['invoice-stats'] })
    },
  })
}
