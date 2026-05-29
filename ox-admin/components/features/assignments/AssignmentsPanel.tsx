'use client'

import { useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Badge } from '@/components/ui/Badge'
import { Skeleton } from '@/components/ui/Skeleton'
import { WorkerRatingStars } from '@/components/features/workers/WorkerRatingStars'
import {
  useProjectAssignments,
  useUnassignProjectWorker,
  type AssignmentRole,
} from '@/lib/queries/useAssignments'
import { AssignWorkerModal } from './AssignWorkerModal'
import { Plus } from 'lucide-react'

const ASSIGNMENT_ALLOWED = new Set([
  'matched',
  'contract_signed',
  'active_escrow',
  'in_execution',
  'closing',
])

interface AssignmentsPanelProps {
  projectId: string
  projectStatus: string
}

export function AssignmentsPanel({ projectId, projectStatus }: AssignmentsPanelProps) {
  const t = useTranslations('projectDetail.assignments')
  const { data: assignments, isLoading } = useProjectAssignments(projectId)
  const unassign = useUnassignProjectWorker(projectId)
  const [modalOpen, setModalOpen] = useState(false)

  const allowed = ASSIGNMENT_ALLOWED.has(projectStatus)

  const assignedIds = useMemo(
    () => new Set((assignments ?? []).map((a) => a.workerId)),
    [assignments],
  )

  const handleRemove = (workerId: string, name: string) => {
    if (!allowed) return
    if (!confirm(t('removeConfirm', { name }))) return
    unassign.mutate(workerId, {
      onError: () => alert(t('unassignError')),
    })
  }

  return (
    <>
      <Card>
        <div className="flex items-center justify-between gap-4 flex-wrap mb-4">
          <div>
            <h3 className="text-text-primary font-semibold">{t('title')}</h3>
            <p className="text-xs text-text-secondary mt-0.5">{t('teamAutoNote')}</p>
          </div>
          <Button
            type="button"
            variant="secondary"
            size="sm"
            disabled={!allowed}
            onClick={() => setModalOpen(true)}
          >
            <Plus className="w-4 h-4" />
            {t('assign')}
          </Button>
        </div>

        {!allowed && (
          <p className="text-sm text-text-secondary mb-4">{t('blockedStatus')}</p>
        )}

        {isLoading ? (
          <div className="space-y-2">
            <Skeleton className="h-12 w-full" />
            <Skeleton className="h-12 w-full" />
          </div>
        ) : !assignments?.length ? (
          <p className="text-sm text-text-secondary">{t('empty')}</p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="text-left text-text-secondary border-b border-border">
                  <th className="pb-2 pr-3 font-medium">{t('columnWorker')}</th>
                  <th className="pb-2 pr-3 font-medium">{t('roleLabel')}</th>
                  <th className="pb-2 pr-3 font-medium">{t('columnAvailability')}</th>
                  <th className="pb-2 font-medium w-[1%]">{t('columnAction')}</th>
                </tr>
              </thead>
              <tbody>
                {assignments.map((row) => (
                  <tr key={row.id} className="border-b border-border/60 last:border-0">
                    <td className="py-3 pr-3">
                      <div className="flex items-center gap-2">
                        <Avatar user={row.worker.user} />
                        <div>
                          <p className="font-medium text-text-primary">
                            {row.worker.user.name}
                          </p>
                          <div className="flex items-center gap-2 mt-0.5">
                            <WorkerRatingStars
                              rating={Number(row.worker.rating)}
                              size="sm"
                            />
                          </div>
                        </div>
                      </div>
                    </td>
                    <td className="py-3 pr-3">
                      <RoleBadge role={row.role} />
                    </td>
                    <td className="py-3 pr-3">
                      <Badge
                        status={row.worker.available ? 'available' : 'occupied'}
                      />
                    </td>
                    <td className="py-3">
                      <Button
                        type="button"
                        variant="ghost"
                        size="sm"
                        disabled={!allowed || unassign.isPending}
                        onClick={() =>
                          handleRemove(row.workerId, row.worker.user.name)
                        }
                      >
                        {t('remove')}
                      </Button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Card>

      <AssignWorkerModal
        projectId={projectId}
        isOpen={modalOpen}
        onClose={() => setModalOpen(false)}
        assignedWorkerIds={assignedIds}
      />
    </>
  )
}

function RoleBadge({ role }: { role: AssignmentRole }) {
  const t = useTranslations('projectDetail.assignments')
  return (
    <span className="inline-flex px-2 py-0.5 rounded-full text-xs bg-surface-hover border border-border text-text-primary">
      {t(`roles.${role}`)}
    </span>
  )
}

function Avatar({
  user,
}: {
  user: { name: string; avatarUrl?: string | null }
}) {
  const initial = user.name?.charAt(0)?.toUpperCase() ?? '?'
  if (user.avatarUrl) {
    return (
      <img
        src={user.avatarUrl}
        alt=""
        className="w-9 h-9 rounded-full object-cover border border-border shrink-0"
      />
    )
  }
  return (
    <div className="w-9 h-9 rounded-full bg-surface-hover border border-border flex items-center justify-center text-xs font-medium text-text-secondary shrink-0">
      {initial}
    </div>
  )
}
