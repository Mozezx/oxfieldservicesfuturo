'use client'

import { useState } from 'react'
import { useParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link, useRouter } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Skeleton } from '@/components/ui/Skeleton'
import { WorkerRatingStars } from '@/components/features/workers/WorkerRatingStars'
import {
  useWorker,
  useUpdateWorker,
  useDeleteWorker,
  type WorkerAccessTier,
} from '@/lib/queries/useWorkers'
import { CheckCircle, XCircle, ArrowLeft } from 'lucide-react'
import toast from 'react-hot-toast'

export default function WorkerDetailPage() {
  const { id } = useParams<{ id: string }>()
  const router = useRouter()
  const t = useTranslations('workerDetail')
  const tCommon = useTranslations('common')
  const { data: worker, isLoading } = useWorker(id)
  const updateWorker = useUpdateWorker(id)
  const deleteWorker = useDeleteWorker()
  const [deleteConfirm, setDeleteConfirm] = useState(false)

  const handleToggleAvailable = () => {
    if (!worker) return
    const next = !worker.available
    updateWorker.mutate(
      { available: next },
      {
        onSuccess: () =>
          toast.success(next ? t('toastAvailable') : t('toastUnavailable')),
        onError: () => toast.error(t('toastError')),
      },
    )
  }

  const handleDeleteWorker = () => {
    if (!worker) return
    deleteWorker.mutate(worker.id, {
      onSuccess: () => {
        toast.success(t('toastWorkerDeleted'))
        router.replace('/workers')
      },
      onError: () => toast.error(t('toastWorkerDeleteError')),
    })
  }

  const handleAccessTier = (accessTier: WorkerAccessTier) => {
    const current = worker?.accessTier ?? 'standard'
    if (!worker || current === accessTier) return
    updateWorker.mutate(
      { accessTier },
      {
        onSuccess: () => toast.success(t('toastAccessTier')),
        onError: () => toast.error(t('toastError')),
      },
    )
  }

  if (isLoading) {
    return (
      <>
        <Header title={t('loadingTitle')} />
        <div className="p-6 space-y-4">
          <Skeleton className="h-8 w-48" />
          <Skeleton className="h-48 w-full" />
        </div>
      </>
    )
  }

  if (!worker) return null

  return (
    <>
      <Header title={worker.user.name} />
      <div className="p-6 space-y-6 max-w-3xl">
        <Link href="/workers" className="inline-flex items-center gap-2 text-text-secondary hover:text-text-primary text-sm">
          <ArrowLeft className="w-4 h-4" /> {t('back')}
        </Link>

        <Card>
          <div className="flex items-start gap-4">
            <div className="w-16 h-16 rounded-full bg-accent/10 flex items-center justify-center text-accent text-2xl font-bold flex-shrink-0">
              {worker.user.name[0]}
            </div>
            <div className="flex-1">
              <h2 className="text-xl font-bold text-text-primary">{worker.user.name}</h2>
              <p className="text-text-secondary text-sm mb-2">{worker.user.email}</p>
              <WorkerRatingStars rating={Number(worker.rating)} />
            </div>
            <Badge status={worker.available ? 'available' : 'occupied'} />
          </div>
        </Card>

        <Card>
          <h3 className="text-text-primary font-semibold mb-4">{t('info')}</h3>
          <div className="grid grid-cols-2 gap-4">
            <div>
              <p className="text-xs text-text-secondary mb-1">{t('nr18')}</p>
              <div className="flex items-center gap-2">
                {worker.shelterCertified
                  ? <CheckCircle className="w-4 h-4 text-accent" />
                  : <XCircle className="w-4 h-4 text-error" />}
                <span className="text-text-primary text-sm">{worker.shelterCertified ? tCommon('yes') : tCommon('no')}</span>
              </div>
            </div>
            <div>
              <p className="text-xs text-text-secondary mb-1">{t('available')}</p>
              <div className="flex items-center gap-2">
                {worker.available
                  ? <CheckCircle className="w-4 h-4 text-accent" />
                  : <XCircle className="w-4 h-4 text-error" />}
                <span className="text-text-primary text-sm">{worker.available ? tCommon('yes') : tCommon('no')}</span>
              </div>
            </div>
          </div>

          <div className="mt-6 pt-4 border-t border-border flex items-center justify-between gap-4">
            <div>
              <p className="text-sm text-text-primary font-medium">
                {worker.available ? t('statusLineAvailable') : t('statusLineUnavailable')}
              </p>
              <p className="text-xs text-text-secondary mt-0.5">
                {worker.available ? t('availableHelpOn') : t('availableHelpOff')}
              </p>
            </div>
            <Button
              variant={worker.available ? 'secondary' : 'primary'}
              size="sm"
              isLoading={updateWorker.isPending}
              onClick={handleToggleAvailable}
            >
              {worker.available ? t('toggleAvailable') : t('toggleUnavailable')}
            </Button>
          </div>
        </Card>

        <Card>
          <h3 className="text-text-primary font-semibold mb-4">{t('accessVisibility')}</h3>
          <p className="text-sm text-text-secondary mb-4">{t('accessVisibilityIntro')}</p>
          <div className="space-y-4">
            <label className="flex items-start gap-3 cursor-pointer rounded-lg border border-border p-3 hover:bg-background-secondary/50 transition-colors">
              <input
                type="radio"
                name="accessTier"
                className="mt-1 accent-accent"
                checked={(worker.accessTier ?? 'standard') === 'standard'}
                disabled={updateWorker.isPending}
                onChange={() => handleAccessTier('standard')}
              />
              <div>
                <p className="text-sm font-medium text-text-primary">{t('accessTierStandard')}</p>
                <p className="text-xs text-text-secondary mt-1">{t('accessTierStandardHelp')}</p>
              </div>
            </label>
            <label className="flex items-start gap-3 cursor-pointer rounded-lg border border-border p-3 hover:bg-background-secondary/50 transition-colors">
              <input
                type="radio"
                name="accessTier"
                className="mt-1 accent-accent"
                checked={(worker.accessTier ?? 'standard') === 'restricted'}
                disabled={updateWorker.isPending}
                onChange={() => handleAccessTier('restricted')}
              />
              <div>
                <p className="text-sm font-medium text-text-primary">{t('accessTierRestricted')}</p>
                <p className="text-xs text-text-secondary mt-1">{t('accessTierRestrictedHelp')}</p>
              </div>
            </label>
          </div>
        </Card>

        <Card>
          <h3 className="text-text-primary font-semibold mb-4">{t('skills')}</h3>
          <div className="flex flex-wrap gap-2">
            {worker.skills.map((skill) => (
              <span key={skill} className="px-3 py-1 bg-accent/10 text-accent rounded-full text-sm">
                {skill}
              </span>
            ))}
          </div>
        </Card>

        <Card className="border-error/30 bg-error-muted/30">
          <h3 className="text-error font-semibold mb-2">{t('dangerZone')}</h3>
          <p className="text-sm text-text-secondary mb-4">{t('deleteWorkerHint')}</p>
          {!deleteConfirm ? (
            <Button variant="danger" size="sm" onClick={() => setDeleteConfirm(true)}>
              {t('deleteWorkerBtn')}
            </Button>
          ) : (
            <div className="space-y-3">
              <p className="text-sm text-text-primary">{t('deleteWorkerConfirmPrompt')}</p>
              <div className="flex flex-wrap gap-2">
                <Button
                  type="button"
                  variant="secondary"
                  size="sm"
                  onClick={() => setDeleteConfirm(false)}
                  disabled={deleteWorker.isPending}
                >
                  {tCommon('cancel')}
                </Button>
                <Button
                  type="button"
                  variant="danger"
                  size="sm"
                  isLoading={deleteWorker.isPending}
                  onClick={handleDeleteWorker}
                >
                  {t('deleteWorkerConfirmBtn')}
                </Button>
              </div>
            </div>
          )}
        </Card>
      </div>
    </>
  )
}
