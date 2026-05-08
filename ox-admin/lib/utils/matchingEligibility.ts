import type { Phase } from '@/lib/queries/useProjects'
import type { ProjectAssignmentRow } from '@/lib/queries/useAssignments'

export function workStarted(phases?: Phase[] | null): boolean {
  return phases?.some((p) => p.status !== 'pending') ?? false
}

/** Lead explícito via assignment ou legado (contrato antes do modelo de assignments). */
export function hasLeadWorker(
  assignments: ProjectAssignmentRow[] | undefined | null,
  contractWorkerId?: string | null,
): boolean {
  const leadAssignment = assignments?.some((a) => a.role === 'lead_worker')
  if (leadAssignment) return true
  return !!contractWorkerId
}

export interface SwapContractGate {
  signedAt?: string | null
  escrow?: { id: string } | null
}

/**
 * Regras alinhadas ao WORKER_ASSIGNMENT_PLAN (pós-pivot): primeiro worker / troca com base em lead + obra iniciada.
 */
export function matchingOperations(args: {
  projectStatus: string
  assignments?: ProjectAssignmentRow[] | null
  contractWorkerId?: string | null
  contract?: SwapContractGate | null
  phases?: Phase[] | null
}): { canOperate: boolean; isFirstAssign: boolean; isSwap: boolean } {
  const ws = workStarted(args.phases)
  const lead = hasLeadWorker(args.assignments, args.contractWorkerId)

  const isFirstAssign =
    args.projectStatus === 'matched' && !lead && !ws

  const c = args.contract
  const isSwap =
    lead &&
    !ws &&
    args.projectStatus === 'contract_signed' &&
    !!c &&
    !c.signedAt &&
    !c.escrow

  return {
    canOperate: isFirstAssign || isSwap,
    isFirstAssign,
    isSwap,
  }
}
