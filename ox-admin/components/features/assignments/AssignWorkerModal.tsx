'use client'

import { useMemo, useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import { Badge } from '@/components/ui/Badge'
import { WorkerRatingStars } from '@/components/features/workers/WorkerRatingStars'
import {
  useAssignProjectWorker,
  useWorkersPicker,
  type AssignmentRole,
} from '@/lib/queries/useAssignments'
import { useCrewsList, useAssignCrewToProject } from '@/lib/queries/useCrews'
import type { Worker } from '@/lib/queries/useWorkers'
import { cn } from '@/lib/utils/cn'

const ROLE_OPTIONS: AssignmentRole[] = [
  'lead_worker',
  'field_worker',
  'supervisor',
]

interface AssignWorkerModalProps {
  projectId: string
  isOpen: boolean
  onClose: () => void
  assignedWorkerIds: Set<string>
}

export function AssignWorkerModal({
  projectId,
  isOpen,
  onClose,
  assignedWorkerIds,
}: AssignWorkerModalProps) {
  const t = useTranslations('projectDetail.assignments')
  const tCommon = useTranslations('common')
  const [mode, setMode] = useState<'individual' | 'crew'>('individual')
  const [search, setSearch] = useState('')
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const [selectedCrewId, setSelectedCrewId] = useState<string | null>(null)
  const [role, setRole] = useState<AssignmentRole>('field_worker')

  const { data: workers = [], isLoading } = useWorkersPicker()
  const { data: crews = [], isLoading: crewsLoading } = useCrewsList()
  const assign = useAssignProjectWorker(projectId)
  const assignCrew = useAssignCrewToProject(projectId)

  const eligible = useMemo(() => {
    const q = search.trim().toLowerCase()
    return workers.filter((w) => {
      if (assignedWorkerIds.has(w.id)) return false
      if (!q) return true
      const name = w.user.name.toLowerCase()
      const email = w.user.email.toLowerCase()
      const skills = w.skills.some((s) => s.toLowerCase().includes(q))
      return name.includes(q) || email.includes(q) || skills
    })
  }, [workers, search, assignedWorkerIds])

  const selectedCrew = useMemo(
    () => crews.find((c) => c.id === selectedCrewId) ?? null,
    [crews, selectedCrewId],
  )

  const handleClose = () => {
    setSearch('')
    setSelectedId(null)
    setSelectedCrewId(null)
    setMode('individual')
    setRole('field_worker')
    onClose()
  }

  const handleConfirm = async () => {
    if (mode === 'individual') {
      if (!selectedId) return
      try {
        await assign.mutateAsync({ workerId: selectedId, role })
        handleClose()
      } catch {
        alert(t('assignError'))
      }
      return
    }

    if (!selectedCrewId) return
    try {
      const result = await assignCrew.mutateAsync({
        crewId: selectedCrewId,
        role,
      })
      const parts = [
        result.assigned.length
          ? t('assignCrewAssigned', { count: result.assigned.length })
          : '',
        result.skippedDuplicate.length
          ? t('assignCrewSkippedDup', { count: result.skippedDuplicate.length })
          : '',
        result.skippedUnavailable.length
          ? t('assignCrewSkippedAvail', { count: result.skippedUnavailable.length })
          : '',
      ].filter(Boolean)
      toast.success(parts.join(' · ') || t('assignCrewNothing'))
      handleClose()
    } catch {
      toast.error(t('assignCrewError'))
    }
  }

  const confirmDisabled =
    mode === 'individual'
      ? !selectedId || assign.isPending
      : !selectedCrewId || assignCrew.isPending

  return (
    <Modal isOpen={isOpen} onClose={handleClose} title={t('modalTitle')} className="max-w-lg">
      <div className="space-y-4">
        <div className="flex rounded-input border border-border p-0.5 bg-surface-hover/50">
          <button
            type="button"
            className={cn(
              'flex-1 rounded-md py-2 text-sm font-medium transition-colors',
              mode === 'individual'
                ? 'bg-surface text-text-primary shadow-sm'
                : 'text-text-secondary hover:text-text-primary',
            )}
            onClick={() => setMode('individual')}
          >
            {t('tabIndividual')}
          </button>
          <button
            type="button"
            className={cn(
              'flex-1 rounded-md py-2 text-sm font-medium transition-colors',
              mode === 'crew'
                ? 'bg-surface text-text-primary shadow-sm'
                : 'text-text-secondary hover:text-text-primary',
            )}
            onClick={() => setMode('crew')}
          >
            {t('tabCrew')}
          </button>
        </div>

        {mode === 'individual' ? (
          <>
            <Input
              placeholder={t('searchPlaceholder')}
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              autoComplete="off"
            />

            <div
              className="border border-border rounded-input max-h-56 overflow-y-auto divide-y divide-border"
              role="listbox"
            >
              {isLoading ? (
                <p className="p-4 text-sm text-text-secondary">{t('loadingWorkers')}</p>
              ) : eligible.length === 0 ? (
                <p className="p-4 text-sm text-text-secondary">
                  {workers.length === 0 ? t('loadingWorkers') : t('noWorkersMatch')}
                </p>
              ) : (
                eligible.map((w) => (
                  <button
                    key={w.id}
                    type="button"
                    role="option"
                    aria-selected={selectedId === w.id}
                    onClick={() => setSelectedId(w.id)}
                    className={cn(
                      'w-full text-left p-3 flex gap-3 hover:bg-surface-hover transition-colors',
                      selectedId === w.id && 'bg-accent/10',
                    )}
                  >
                    <Avatar user={w.user} />
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-2 flex-wrap">
                        <span className="font-medium text-text-primary truncate">{w.user.name}</span>
                        <WorkerRatingStars rating={Number(w.rating)} size="sm" />
                        <Badge status={w.available ? 'available' : 'occupied'} />
                      </div>
                      <p className="text-xs text-text-secondary truncate mt-0.5">
                        {w.skills.slice(0, 4).join(' · ')}
                        {w.skills.length > 4 ? '…' : ''}
                      </p>
                    </div>
                  </button>
                ))
              )}
            </div>
          </>
        ) : (
          <div className="space-y-3">
            <label className="text-sm font-medium text-text-primary block">
              {t('crewSelectLabel')}
            </label>
            <select
              value={selectedCrewId ?? ''}
              onChange={(e) =>
                setSelectedCrewId(e.target.value ? e.target.value : null)
              }
              className="w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30"
              disabled={crewsLoading}
            >
              <option value="">{t('crewSelectPlaceholder')}</option>
              {crews.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name} ({c.members.length})
                </option>
              ))}
            </select>
            {crews.length === 0 && !crewsLoading ? (
              <p className="text-sm text-text-secondary">{t('assignCrewEmpty')}</p>
            ) : null}
            {selectedCrew ? (
              <div>
                <p className="text-xs font-medium text-text-secondary uppercase tracking-wide mb-2">
                  {t('crewPreviewTitle')}
                </p>
                <ul className="border border-border rounded-input divide-y divide-border max-h-40 overflow-y-auto">
                  {selectedCrew.members.length === 0 ? (
                    <li className="p-3 text-sm text-text-secondary">{t('crewPreviewEmpty')}</li>
                  ) : (
                    selectedCrew.members.map((m) => (
                      <li key={m.workerId} className="p-2.5 flex items-center gap-2">
                        <Avatar user={m.worker.user} />
                        <span className="text-sm text-text-primary truncate">{m.worker.user.name}</span>
                      </li>
                    ))
                  )}
                </ul>
              </div>
            ) : null}
          </div>
        )}

        <div>
          <label className="text-sm font-medium text-text-primary block mb-1.5">
            {t('roleLabel')}
          </label>
          <select
            value={role}
            onChange={(e) => setRole(e.target.value as AssignmentRole)}
            className="w-full bg-surface border border-border rounded-input px-4 py-2.5 text-text-primary focus:outline-none focus:border-accent focus:ring-1 focus:ring-accent/30"
          >
            {ROLE_OPTIONS.map((r) => (
              <option key={r} value={r}>
                {t(`roles.${r}`)}
              </option>
            ))}
          </select>
        </div>

        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={handleClose}>
            {tCommon('cancel')}
          </Button>
          <Button
            type="button"
            variant="primary"
            disabled={confirmDisabled}
            onClick={() => void handleConfirm()}
          >
            {tCommon('confirm')}
          </Button>
        </div>
      </div>
    </Modal>
  )
}

function Avatar({ user }: { user: Worker['user'] & { avatarUrl?: string | null } }) {
  const initial = user.name?.charAt(0)?.toUpperCase() ?? '?'
  if (user.avatarUrl) {
    return (
      <img
        src={user.avatarUrl}
        alt=""
        className="w-10 h-10 rounded-full object-cover shrink-0 border border-border"
      />
    )
  }
  return (
    <div className="w-10 h-10 rounded-full bg-surface-hover border border-border flex items-center justify-center text-sm font-medium text-text-secondary shrink-0">
      {initial}
    </div>
  )
}
