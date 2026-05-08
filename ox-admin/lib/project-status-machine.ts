/** Espelha `ox-backend/src/common/state-machine/project.machine.ts` para updates otimistas no admin. */
export function getNextProjectStatus(currentStatus: string, event: string): string | null {
  const transitions: Record<string, Record<string, string>> = {
    draft: { READY: 'matched' },
    contract_signed: { PAY: 'active_escrow' },
    active_escrow: { START: 'in_execution' },
    in_execution: { COMPLETE: 'closing' },
    closing: { CONFIRM: 'closed' },
  }
  return transitions[currentStatus]?.[event] ?? null
}
