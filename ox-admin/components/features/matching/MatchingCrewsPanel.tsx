'use client'

import { useState } from 'react'
import axios from 'axios'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Users } from 'lucide-react'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  useAssignCrewToProject,
  useCrewsList,
  type CrewRow,
} from '@/lib/queries/useCrews'
import toast from 'react-hot-toast'

interface MatchingCrewsPanelProps {
  projectId: string
  disabled?: boolean
}

export function MatchingCrewsPanel({
  projectId,
  disabled,
}: MatchingCrewsPanelProps) {
  const t = useTranslations('matching.crews')
  const tCommon = useTranslations('common')
  const { data: crews, isLoading } = useCrewsList({ enabled: !disabled })
  const { mutate, isPending } = useAssignCrewToProject(projectId)
  const [selected, setSelected] = useState<CrewRow | null>(null)

  const handleAssign = () => {
    if (!selected) return
    mutate(
      { crewId: selected.id },
      {
        onSuccess: (data) => {
          const parts: string[] = []
          if (data.skippedDuplicate.length > 0) {
            parts.push(
              t('skippedDup', { count: data.skippedDuplicate.length }),
            )
          }
          if (data.skippedUnavailable.length > 0) {
            parts.push(
              t('skippedUnavailable', {
                count: data.skippedUnavailable.length,
              }),
            )
          }
          const suffix = parts.length > 0 ? ` ${parts.join(' ')}` : ''
          toast.success(
            t('toastOk', { count: data.assigned.length }) + suffix,
          )
          setSelected(null)
        },
        onError: (error) => {
          let message = t('errorAssign')
          if (axios.isAxiosError(error)) {
            const res = error.response?.data as
              | { message?: string | string[] }
              | undefined
            const apiMessage = Array.isArray(res?.message)
              ? res?.message.join(', ')
              : res?.message
            if (apiMessage) message = apiMessage
          }
          toast.error(message)
        },
      },
    )
  }

  if (isLoading) {
    return (
      <div className="space-y-3">
        {[1, 2].map((i) => (
          <Skeleton key={i} className="h-28 w-full rounded-card" />
        ))}
      </div>
    )
  }

  if (!crews?.length) {
    return (
      <Card>
        <div className="flex flex-col items-center text-center py-8 px-4 gap-3">
          <Users className="w-10 h-10 text-text-disabled" />
          <p className="text-text-secondary text-sm">{t('empty')}</p>
          <Link
            href="/crews"
            className="text-accent text-sm font-medium hover:underline"
          >
            {t('goToCrews')}
          </Link>
        </div>
      </Card>
    )
  }

  return (
    <>
      <div className="space-y-3">
        {crews.map((crew) => {
          const names = crew.members
            .map((m) => m.worker.user.name)
            .filter(Boolean)
          const preview =
            names.length <= 3
              ? names.join(', ')
              : `${names.slice(0, 3).join(', ')} +${names.length - 3}`

          return (
            <Card
              key={crew.id}
              className="hover:border-accent/50 transition-colors"
            >
              <div className="flex items-start justify-between gap-4">
                <div className="flex-1 min-w-0">
                  <div className="flex items-center gap-2 mb-1">
                    <div className="w-9 h-9 rounded-full bg-accent/10 flex items-center justify-center text-accent shrink-0">
                      <Users className="w-4 h-4" />
                    </div>
                    <div className="min-w-0">
                      <p className="text-text-primary font-medium truncate">
                        {crew.name}
                      </p>
                      <p className="text-xs text-text-secondary">
                        {t('memberCount', { count: crew.members.length })}
                      </p>
                    </div>
                  </div>
                  {preview ? (
                    <p className="text-xs text-text-secondary mt-2 line-clamp-2">
                      {preview}
                    </p>
                  ) : null}
                  {crew.description ? (
                    <p className="text-xs text-text-disabled mt-1 line-clamp-2">
                      {crew.description}
                    </p>
                  ) : null}
                </div>
                <Button
                  variant="primary"
                  size="sm"
                  className="shrink-0"
                  disabled={disabled || crew.members.length === 0}
                  onClick={() => setSelected(crew)}
                >
                  {t('assign')}
                </Button>
              </div>
            </Card>
          )
        })}
      </div>

      <Modal
        isOpen={!!selected}
        onClose={() => setSelected(null)}
        title={t('confirmTitle')}
      >
        <p className="text-text-secondary mb-6">
          {t('confirmBody', { name: selected?.name ?? '' })}
        </p>
        <div className="flex gap-3 justify-end">
          <Button variant="ghost" onClick={() => setSelected(null)}>
            {tCommon('cancel')}
          </Button>
          <Button
            variant="primary"
            isLoading={isPending}
            onClick={handleAssign}
          >
            {tCommon('confirm')}
          </Button>
        </div>
      </Modal>
    </>
  )
}
