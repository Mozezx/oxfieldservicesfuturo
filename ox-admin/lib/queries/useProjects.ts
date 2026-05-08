import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import api from '../api'

export interface CreateProjectPayload {
  title: string
  budget: number
  location: string
  deadline?: string
  clientId?: string
  clientEmail?: string
  submit?: boolean
  templateId?: string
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
  createdAt: string
  generatedBy?: {
    id?: string
    name?: string | null
    email?: string | null
  } | null
  progress?: number | null
  errorMessage?: string | null
}

export function useProjects(status?: string) {
  return useQuery({
    queryKey: ['projects', status],
    queryFn: async () => {
      const params: Record<string, string | number> = { take: 100 }
      if (status) params.status = status
      const { data } = await api.get('/projects', { params })
      return (Array.isArray(data) ? data : data?.data ?? data?.items ?? []) as Project[]
    },
  })
}

export function useProject(id: string) {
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
    onSuccess: (data) => {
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
    onSuccess: (_data, { id }) => {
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
    onSuccess: (_data, { id }) => {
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
      return data as ProjectReport
    },
    onSuccess: () => {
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
    mutationFn: async (input: { phaseId: string; assignedWorkerId: string | null }) => {
      const { data } = await api.patch<Phase>(
        `/projects/${projectId}/phases/${input.phaseId}`,
        { assignedWorkerId: input.assignedWorkerId },
      )
      return data
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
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
    onSuccess: () => {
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
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['projects', projectId, 'public-token'] })
      qc.invalidateQueries({ queryKey: ['projects', projectId] })
    },
  })
}
