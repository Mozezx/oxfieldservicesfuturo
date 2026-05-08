'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { Skeleton } from '@/components/ui/Skeleton'
import { TemplateForm, isTemplateCategory } from '@/components/features/templates/TemplateForm'
import {
  useTemplatesList,
  useDeactivateTemplate,
  type ProjectTemplateRow,
} from '@/lib/queries/useTemplates'
import { cn } from '@/lib/utils/cn'
import { Layers, LayoutTemplate, PlusCircle } from 'lucide-react'

function categoryBadgeClass(cat: string | null): string {
  switch (cat) {
    case 'electrical':
      return 'bg-warning-muted text-warning'
    case 'plumbing':
      return 'bg-info-muted text-info'
    case 'roofing':
      return 'bg-amber-100 text-amber-800'
    case 'other':
      return 'bg-slate-100 text-slate-600'
    default:
      return 'bg-surface-hover text-text-secondary'
  }
}

export function TemplatesPageClient() {
  const t = useTranslations('templates')
  const tNav = useTranslations('nav')
  const { data: templates, isLoading } = useTemplatesList({ manage: true })
  const deactivateMut = useDeactivateTemplate()

  const [formOpen, setFormOpen] = useState(false)
  const [editing, setEditing] = useState<ProjectTemplateRow | null>(null)
  const [confirmDeactivate, setConfirmDeactivate] = useState<ProjectTemplateRow | null>(null)

  function openNew() {
    setEditing(null)
    setFormOpen(true)
  }

  function openEdit(row: ProjectTemplateRow) {
    setEditing(row)
    setFormOpen(true)
  }

  function closeForm() {
    setFormOpen(false)
    setEditing(null)
  }

  async function confirmDelete() {
    if (!confirmDeactivate) return
    try {
      await deactivateMut.mutateAsync(confirmDeactivate.id)
      toast.success(t('deactivatedToast'))
      setConfirmDeactivate(null)
    } catch {
      toast.error(t('deactivateError'))
    }
  }

  function categoryLabel(cat: string | null): string {
    if (!cat) return t('categoryLabels.uncategorized')
    return isTemplateCategory(cat) ? t(`categoryLabels.${cat}`) : cat
  }

  return (
    <>
      <Header title={tNav('templates')} />
      <div className="p-6 max-w-6xl mx-auto space-y-6">
        <PageHeader
          title={t('title')}
          subtitle={t('subtitle')}
          actions={
            <Button variant="primary" onClick={openNew}>
              <PlusCircle className="w-4 h-4" />
              {t('newTemplate')}
            </Button>
          }
        />

        {isLoading ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            <Skeleton className="h-40 rounded-card" />
            <Skeleton className="h-40 rounded-card" />
            <Skeleton className="h-40 rounded-card" />
          </div>
        ) : !templates?.length ? (
          <div className="flex flex-col items-center justify-center py-16 text-center border border-dashed border-border rounded-card">
            <LayoutTemplate className="w-14 h-14 text-text-disabled mb-3" />
            <p className="text-text-secondary text-sm max-w-sm">{t('empty')}</p>
            <Button variant="primary" className="mt-4" onClick={openNew}>
              {t('newTemplate')}
            </Button>
          </div>
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            {templates.map((tpl) => (
              <div
                key={tpl.id}
                className={cn(
                  'rounded-card border border-border bg-surface shadow-sm flex flex-col',
                  !tpl.isActive && 'opacity-60',
                )}
              >
                <div className="p-4 flex-1 space-y-2">
                  <div className="flex items-start justify-between gap-2">
                    <h3 className="font-semibold text-text-primary leading-snug">{tpl.name}</h3>
                    <span
                      className={cn(
                        'shrink-0 text-[10px] font-semibold uppercase px-2 py-0.5 rounded-full',
                        categoryBadgeClass(tpl.category),
                      )}
                    >
                      {categoryLabel(tpl.category)}
                    </span>
                  </div>
                  <div className="flex flex-wrap items-center gap-3 text-sm text-text-secondary">
                    <span className="inline-flex items-center gap-1">
                      <Layers className="w-4 h-4" />
                      {t('phaseCount', { count: tpl.phaseTemplates.length })}
                    </span>
                    <span
                      className={cn(
                        'text-[10px] font-semibold uppercase px-2 py-0.5 rounded-full',
                        tpl.isActive
                          ? 'bg-success-muted text-success'
                          : 'bg-slate-200 text-slate-600',
                      )}
                    >
                      {tpl.isActive ? t('statusActive') : t('statusInactive')}
                    </span>
                  </div>
                </div>
                <div className="px-4 py-3 border-t border-border flex flex-wrap gap-2">
                  <Button variant="secondary" size="sm" onClick={() => openEdit(tpl)}>
                    {t('edit')}
                  </Button>
                  {tpl.isActive && (
                    <Button
                      variant="ghost"
                      size="sm"
                      className="text-error hover:text-error hover:bg-error-muted"
                      onClick={() => setConfirmDeactivate(tpl)}
                    >
                      {t('deactivate')}
                    </Button>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>

      <Modal
        isOpen={formOpen}
        onClose={closeForm}
        title={editing ? t('modalEditTitle') : t('modalNewTitle')}
        className="max-w-2xl w-full max-h-[calc(100vh-2rem)] overflow-y-auto"
      >
        <TemplateForm initial={editing} onSuccess={closeForm} onCancel={closeForm} />
      </Modal>

      <Modal
        isOpen={!!confirmDeactivate}
        onClose={() => setConfirmDeactivate(null)}
        title={t('confirmDeactivateTitle')}
      >
        <p className="text-sm text-text-secondary mb-4">{t('confirmDeactivateBody')}</p>
        <div className="flex justify-end gap-2">
          <Button variant="secondary" onClick={() => setConfirmDeactivate(null)}>
            {t('cancel')}
          </Button>
          <Button
            variant="danger"
            onClick={confirmDelete}
            isLoading={deactivateMut.isPending}
            disabled={deactivateMut.isPending}
          >
            {t('deactivate')}
          </Button>
        </div>
      </Modal>
    </>
  )
}
