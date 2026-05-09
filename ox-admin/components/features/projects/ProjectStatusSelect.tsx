'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { useAdvanceProjectStatusManual, useUpdateProjectStatus } from '@/lib/queries/useProjects'
import toast from 'react-hot-toast'

export const PROJECT_STATUS_TRANSITIONS: Record<string, string[]> = {
  draft:           ['READY'],
  matched:         [],
  contract_signed: ['PAY'],
  active_escrow:   ['START'],
  in_execution:    ['COMPLETE'],
  closing:         ['CONFIRM'],
}

export function hasStatusTransitions(status: string): boolean {
  return (PROJECT_STATUS_TRANSITIONS[status] ?? []).length > 0
}

interface Props {
  projectId: string
  currentStatus: string
  allowManualAdvance?: boolean
}

export function ProjectStatusSelect({ projectId, currentStatus, allowManualAdvance = false }: Props) {
  const t = useTranslations('projectStatus')
  const tCommon = useTranslations('common')
  const available = PROJECT_STATUS_TRANSITIONS[currentStatus] ?? []
  const [selected, setSelected] = useState<string | null>(null)
  const [manualTarget, setManualTarget] = useState<'closing' | 'closed' | null>(null)
  const { mutate, isPending } = useUpdateProjectStatus()
  const { mutate: mutateManual, isPending: isManualPending } = useAdvanceProjectStatusManual()

  const handleConfirm = () => {
    if (!selected) return
    mutate({ id: projectId, event: selected }, {
      onSuccess: () => { toast.success(t('toastOk')); setSelected(null) },
      onError: () => toast.error(t('toastErr')),
    })
  }

  const labelFor = (event: string) =>
    t(event as 'READY' | 'PAY' | 'START' | 'COMPLETE' | 'CONFIRM')

  const manualButtons = allowManualAdvance
    ? [
        { status: 'closing' as const, label: t('manualClosing') },
        { status: 'closed' as const, label: t('manualClosed') },
      ]
    : []

  if (available.length === 0 && manualButtons.length === 0) return null

  return (
    <>
      <div className="flex gap-2 flex-wrap items-center">
        {available.map((event) => (
          <Button
            key={event}
            variant="secondary"
            size="sm"
            onClick={() => setSelected(event)}
          >
            {labelFor(event)}
          </Button>
        ))}
        {manualButtons.map((option) => (
          <Button
            key={option.status}
            variant={currentStatus === option.status ? 'primary' : 'secondary'}
            size="sm"
            disabled={currentStatus === option.status || (currentStatus !== 'in_execution' && currentStatus !== 'closing')}
            onClick={() => setManualTarget(option.status)}
          >
            {option.label}
          </Button>
        ))}
      </div>

      <Modal
        isOpen={!!selected}
        onClose={() => setSelected(null)}
        title={t('confirmTitle')}
      >
        <p className="text-text-secondary mb-6">
          {t.rich('confirmPrompt', {
            action: selected ? labelFor(selected) : '',
            strong: (chunks) => <strong>{chunks}</strong>,
          })}
        </p>
        <div className="flex gap-3 justify-end">
          <Button variant="ghost" onClick={() => setSelected(null)}>
            {tCommon('cancel')}
          </Button>
          <Button
            variant="primary"
            isLoading={isPending}
            onClick={handleConfirm}
          >
            {tCommon('confirm')}
          </Button>
        </div>
      </Modal>

      <Modal
        isOpen={!!manualTarget}
        onClose={() => setManualTarget(null)}
        title={t('manualConfirmTitle')}
      >
        <p className="text-text-secondary mb-6">
          {t('manualConfirmPrompt')}
        </p>
        <div className="flex gap-3 justify-end">
          <Button variant="ghost" onClick={() => setManualTarget(null)}>
            {tCommon('cancel')}
          </Button>
          <Button
            variant="primary"
            isLoading={isManualPending}
            onClick={() => {
              if (!manualTarget) return
              mutateManual(
                { id: projectId, status: manualTarget },
                {
                  onSuccess: () => {
                    toast.success(t('toastOk'))
                    setManualTarget(null)
                  },
                  onError: () => toast.error(t('toastErr')),
                },
              )
            }}
          >
            {tCommon('confirm')}
          </Button>
        </div>
      </Modal>
    </>
  )
}
