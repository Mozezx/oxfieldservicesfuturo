'use client'

import { useEffect, useState } from 'react'
import { useTranslations } from 'next-intl'
import toast from 'react-hot-toast'
import { AlertTriangle } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { useDeleteProject } from '@/lib/queries/useProjects'

interface DeleteProjectModalProps {
  /** Obra a apagar; `null` mantém o modal fechado. */
  project: { id: string; title: string } | null
  isOpen: boolean
  onClose: () => void
  /** Chamado após apagar com sucesso (ex.: navegar para a lista). */
  onDeleted?: (id: string) => void
}

/**
 * Confirmação destrutiva para apagar uma obra em QUALQUER estado.
 * Exige escrever o nome da obra (type-to-confirm) antes de habilitar o botão —
 * a exclusão é irreversível e em cascata (ver backend: ProjectsService.remove force).
 */
export function DeleteProjectModal({
  project,
  isOpen,
  onClose,
  onDeleted,
}: DeleteProjectModalProps) {
  const t = useTranslations('projects.delete')
  const deleteMut = useDeleteProject()
  const [confirmText, setConfirmText] = useState('')

  // Limpa o campo sempre que abre ou troca de obra.
  useEffect(() => {
    if (isOpen) setConfirmText('')
  }, [isOpen, project?.id])

  const title = project?.title ?? ''
  const matches =
    title.length > 0 &&
    confirmText.trim().toLowerCase() === title.trim().toLowerCase()

  async function handleConfirm() {
    if (!project || !matches || deleteMut.isPending) return
    try {
      await deleteMut.mutateAsync({ id: project.id, force: true })
      toast.success(t('success'))
      onDeleted?.(project.id)
      onClose()
    } catch {
      toast.error(t('error'))
    }
  }

  return (
    <Modal isOpen={isOpen} onClose={onClose} title={t('title')} className="max-w-md">
      <div className="space-y-4">
        <div className="flex gap-3">
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-error-muted text-error">
            <AlertTriangle className="h-5 w-5" />
          </span>
          <div className="min-w-0">
            <p className="text-sm text-text-secondary leading-relaxed">{t('subtitle')}</p>
            <p className="mt-0.5 text-sm font-semibold text-text-primary break-words">
              {title}
            </p>
          </div>
        </div>

        <div className="rounded-lg border border-error/30 bg-error-muted/60 px-3 py-2.5 text-xs leading-relaxed text-error">
          {t('consequences')}
        </div>

        <div className="space-y-1.5">
          <label className="block text-xs font-medium text-text-secondary">
            {t('typePrompt')}
          </label>
          <input
            type="text"
            value={confirmText}
            onChange={(e) => setConfirmText(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && matches) handleConfirm()
            }}
            placeholder={title}
            autoFocus
            className="w-full rounded-input border border-border bg-surface px-3 py-2 text-sm text-text-primary placeholder:text-text-disabled focus:border-error focus:outline-none"
          />
        </div>

        <div className="flex justify-end gap-2 pt-1">
          <Button variant="secondary" onClick={onClose} disabled={deleteMut.isPending}>
            {t('cancel')}
          </Button>
          <Button
            variant="danger"
            onClick={handleConfirm}
            disabled={!matches}
            isLoading={deleteMut.isPending}
          >
            {t('confirm')}
          </Button>
        </div>
      </div>
    </Modal>
  )
}
