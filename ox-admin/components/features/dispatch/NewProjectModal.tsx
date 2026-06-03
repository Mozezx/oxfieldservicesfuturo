'use client'

import { useTranslations } from 'next-intl'
import { Modal } from '@/components/ui/Modal'
import { CreateProjectForm } from '@/components/features/projects/CreateProjectForm'
import type { Project } from '@/lib/queries/useProjects'

interface NewProjectModalProps {
  open: boolean
  onClose: () => void
  /** Fired after the project is created (and the share step is dismissed). */
  onCreated: (project: Project) => void
}

/**
 * Hosts the full project wizard inside an overlay so the dispatch board/timeline
 * stays mounted behind it — creating an obra never leaves the route.
 */
export function NewProjectModal({ open, onClose, onCreated }: NewProjectModalProps) {
  const t = useTranslations('createProject')

  return (
    <Modal isOpen={open} onClose={onClose} title={t('pageTitle')} className="max-w-6xl">
      <CreateProjectForm onSuccess={onCreated} onCancel={onClose} />
    </Modal>
  )
}
