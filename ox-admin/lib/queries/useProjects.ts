import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'
import { getNextProjectStatus } from '../project-status-machine'
import { useAdminProjectPostgresRealtime } from '../realtime/useAdminProjectPostgresRealtime'

export interface CreateProjectPayload {
  title: string
  budget: number
  location: string
  deadline?: string
  clientId?: string
  clientEmail?: string
  submit?: boolean
  templateId?: string
  latitude?: number
  longitude?: number
  geofenceRadiusM?: number
  phases?: {
    name: string
    order: number
    amount: number
    checklist?: { label: string; requiresPhoto?: boolean; order?: number }[]
  }[]
}

export interface Project {
  id: string
  title: string
  status: string
  budget: number
  location: string
  deadline?: string
  createdAt: string
  /** Portal URL when API has CLIENT_PORTAL_URL */
  publicUrl?: string | null
  latitude?: number | null
  longitude?: number | null
  geofenceRadiusM?: number | null
  organization?: { id?: string; name: string } | null
  /** Last optional identify submission from public portal */
  publicPortalIdentifiedAt?: string | null
  client: { id: string; name: string; email: string }
  phases?: Phase[]
  contract?: Contract
  /** Active ProjectAssignment rows (removedAt null); included on list responses for admin dashboards. */
  _count?: { assignments: number }
}

export interface Phase {
  id: string
  name: string
  status: string
  order: number
  amount: number
  reworkReason?: string | null
  assignedWorkerId?: string | null
  assignedWorker?: {
    id: string
    user: { id: string; name: string; avatarUrl?: string | null }
  } | null
  evidences?: Evidence[]
}

export interface Evidence {
  id: string
  type: string
  url: string
  uploadedAt: string
  latitude?: number | null
  longitude?: number | null
  gpsAccuracy?: number | null
  capturedAt?: string | null
}

export interface ProjectEvidenceComment {
  id: string
  content: string
  createdAt: string
}

export interface ProjectEvidence {
  id: string
  type: string
  url: string
  uploadedAt: string
  note?: string | null
  latitude?: number | null
  longitude?: number | null
  gpsAccuracy?: number | null
  capturedAt?: string | null
  uploader?: { id: string; name: string; avatarUrl?: string | null; role?: string } | null
  comments?: ProjectEvidenceComment[]
}

export interface Contract {
  id: string
  workerId: string
  totalAmount: number
  signedAt?: string | null
  worker?: { id: string; user: { name: string } }
  escrow?: { id: string } | null
}

export type ProjectReportType = 'FULL' | 'DAILY_LOG' | 'PHASE_SUMMARY' | 'PAYMENT_SUMMARY'
export type ProjectReportStatus = 'PENDING' | 'PROCESSING' | 'COMPLETED' | 'FAILED'

export interface ProjectReport {
  id: string
  type: ProjectReportType
  status: ProjectReportStatus
  fileUrl?: string | null
  /** API field (`generatedAt` from Nest). */
  generatedAt: string
  generatedBy?: {
    id?: string
    name?: string | null
    email?: string | null
  } | null
  progress?: number | null
  errorMessage?: string | null
}

export async function fetchProjectsList(
  status?: string,
  opts?: { cursor?: string; active?: boolean },
): Promise<Project[]> {
  const params: Record<string, string | number> = { take: 100 }
  if (status) params.status = status
  if (opts?.cursor) params.cursor = opts.cursor
  if (opts?.active) params.active = 'true'
  const { data } = await api.get('/projects', { params })
  return (Array.isArray(data) ? data : data?.data ?? data?.items ?? []) as Project[]
}

export function useProjects(status?: string, opts?: { active?: boolean }) {
  return useQuery({
    queryKey: ['projects', status, opts?.active ?? false],
    queryFn: () => fetchProjectsList(status, { active: opts?.active }),
  })
}

export function useMapProjects() {
  return useQuery({
    queryKey: ['projects', 'map', 'active'],
    queryFn: () => fetchProjectsList(undefined, { active: true }),
    staleTime: 60_000,
  })
}

export function useProject(id: string) {
  useAdminProjectPostgresRealtime(id || undefined)
  return useQuery({
    queryKey: ['projects', id],
    queryFn: async () => {
      const { data } = await api.get(`/projects/${id}`)
      return data as Project
    },
    enabled: !!id,
  })
}

export function useCreateProject() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: CreateProjectPayload) => {
      const { data } = await api.post<Project>('/projects', payload)
      return data
    },
    onSettled: (data) => {
      qc.invalidateQueries({ queryKey: ['projects'] })
      if (data?.id) {
        qc.invalidateQueries({ queryKey: ['projects', data.id] })
      }
    },
  })
}

export function useUpdateProjectStatus() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, event }: { id: string; event: string }) =>
      api.patch(`/projects/${id}/status`, { event }),
    onMutate: async ({ id, event }) => {
      await qc.cancelQueries({ queryKey: ['projects'] })
      const previousDetail = qc.getQueryData<Project>(['projects', id])
      const next =
        previousDetail && getNextProjectStatus(previousDetail.status, event)
      if (next && previousDetail) {
        qc.setQueryData<Project>(['projects', id], {
          ...previousDetail,
          status: next,
        })
        qc.setQueriesData<Project[]>(
          {
            predicate: (q) =>
              q.queryKey[0] === 'projects' &&
              q.queryKey.length === 2 &&
              Array.isArray(q.state.data),
          },
          (old) =>
            old?.map((p) => (p.id === id ? { ...p, status: next } : p)) ?? old,
        )
      }
      return { previousDetail }
    },
    onError: (_e, { id }, ctx) => {
      if (ctx?.previousDetail) {
        qc.setQueryData(['projects', id], ctx.previousDetail)
      }
    },
    onSettled: (_d, _e, { id }) => {
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['projects', id] })
    },
  })
}

export function useAdvanceProjectStatusManual() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, status }: { id: string; status: 'closing' | 'closed' }) =>
      api.patch(`/projects/${id}/advance-status`, { status }),
    onMutate: async ({ id, status }) => {
      await qc.cancelQueries({ queryKey: ['projects'] })
      const previousDetail = qc.getQueryData<Project>(['projects', id])
      if (previousDetail) {
        qc.setQueryData<Project>(['projects', id], {
          ...previousDetail,
          status,
        })
        qc.setQueriesData<Project[]>(
          {
            predicate: (q) =>
              q.queryKey[0] === 'projects' &&
              q.queryKey.length === 2 &&
              Array.isArray(q.state.data),
          },
          (old) =>
            old?.map((p) => (p.id === id ? { ...p, status } : p)) ?? old,
        )
      }
      return { previousDetail }
    },
    onError: (_e, { id }, ctx) => {
      if (ctx?.previousDetail) {
        qc.setQueryData(['projects', id], ctx.previousDetail)
      }
    },
    onSettled: (_d, _e, { id }) => {
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['projects', id] })
    },
  })
}

export function useProjectEvidences(projectId: string) {
  return useQuery({
    queryKey: ['projects', projectId, 'evidences'],
    queryFn: async () => {
      const { data } = await api.get(`/projects/${projectId}/evidences`)
      return (Array.isArray(data) ? data : data?.data ?? []) as ProjectEvidence[]
    },
    enabled: !!projectId,
  })
}

export function useProjectReports(projectId: string) {
  return useQuery({
    queryKey: ['projects', projectId, 'reports'],
    queryFn: async () => {
      const { data } = await api.get(`/projects/${projectId}/reports`)
      return (Array.isArray(data) ? data : data?.data ?? data?.items ?? []) as ProjectReport[]
    },
    enabled: !!projectId,
  })
}

export function useGenerateProjectReport(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (type: ProjectReportType) => {
      const { data } = await api.post(`/projects/${projectId}/reports`, { type })
      const body = data as { reportId?: string; id?: string }
      const id = body.reportId ?? body.id
      if (!id) throw new Error('Missing report id')
      return { id } as Pick<ProjectReport, 'id'>
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['projects', projectId, 'reports'] })
    },
  })
}

export function useProjectReportStatus(projectId: string, reportId: string) {
  return useQuery({
    queryKey: ['projects', projectId, 'reports', reportId, 'status'],
    queryFn: async () => {
      const { data } = await api.get(`/projects/${projectId}/reports/${reportId}/status`)
      return data as ProjectReport
    },
    enabled: !!projectId && !!reportId,
  })
}

export function usePatchProjectPhase(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: {
      phaseId: string
      name?: string
      assignedWorkerId?: string | null
      scheduledStartAt?: string | null
      scheduledEndAt?: string | null
    }) => {
      const body: Record<string, unknown> = {}
      if ('name' in input) body.name = input.name
      if ('assignedWorkerId' in input) body.assignedWorkerId = input.assignedWorkerId
      if ('scheduledStartAt' in input) body.scheduledStartAt = input.scheduledStartAt
      if ('scheduledEndAt' in input) body.scheduledEndAt = input.scheduledEndAt
      const { data } = await api.patch<Phase>(
        `/projects/${projectId}/phases/${input.phaseId}`,
        body,
      )
      return data
    },
    onMutate: async (input) => {
      await qc.cancelQueries({ queryKey: ['projects', projectId] })
      const previous = qc.getQueryData<Project>(['projects', projectId])
      if (previous?.phases?.length) {
        qc.setQueryData<Project>(['projects', projectId], {
          ...previous,
          phases: previous.phases.map((ph) =>
            ph.id === input.phaseId
              ? { ...ph, ...input }
              : ph,
          ),
        })
      }
      return { previous }
    },
    onError: (_e, _v, ctx) => {
      if (ctx?.previous) {
        qc.setQueryData(['projects', projectId], ctx.previous)
      }
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
      qc.invalidateQueries({ queryKey: ['assignments', 'project', projectId] })
      qc.invalidateQueries({ queryKey: ['dispatch'] })
    },
  })
}

export interface UpdateProjectPayload {
  title?: string
  location?: string
  budget?: number
  deadline?: string
  latitude?: number | null
  longitude?: number | null
  geofenceRadiusM?: number | null
}

export function useUpdateProject(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: UpdateProjectPayload) => {
      const { data } = await api.patch<Project>(`/projects/${projectId}`, payload)
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['projects'] })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
    },
  })
}

/**
 * Apaga uma obra.
 *
 * Sem `force` o backend só remove rascunhos (draft). Com `force: true` (apenas
 * admin) remove a obra em QUALQUER estado, em cascata (fases, evidências,
 * contrato, escrow, pagamentos, faturas, relatórios). Aceita um `id` solto
 * (compatível com chamadas antigas) ou `{ id, force }`.
 */
export function useDeleteProject() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (input: string | { id: string; force?: boolean }) => {
      const id = typeof input === 'string' ? input : input.id
      const force = typeof input === 'string' ? false : input.force === true
      await api.delete(`/projects/${id}`, force ? { params: { force: 'true' } } : undefined)
      return id
    },
    onSettled: (id) => {
      qc.invalidateQueries({ queryKey: ['projects'] })
      if (id) qc.removeQueries({ queryKey: ['projects', id] })
    },
  })
}

export function useAddProjectPhase(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async (payload: { name: string; amount: number; order?: number; checklist?: { label: string; requiresPhoto?: boolean }[] }) => {
      const { data } = await api.post<Phase>(`/projects/${projectId}/phases`, payload)
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
    },
  })
}

export type ProjectPublicTokenResponse = { token: string }

export function useProjectPublicToken(projectId: string) {
  return useQuery({
    queryKey: ['projects', projectId, 'public-token'],
    queryFn: async () => {
      const { data } = await api.get<ProjectPublicTokenResponse>(`/projects/${projectId}/public-token`)
      return data
    },
    enabled: !!projectId,
  })
}

export function useRegenerateProjectPublicToken(projectId: string) {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: async () => {
      const { data } = await api.post<ProjectPublicTokenResponse>(
        `/projects/${projectId}/public-token/regenerate`,
      )
      return data
    },
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['projects', projectId, 'public-token'] })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
    },
  })
}
