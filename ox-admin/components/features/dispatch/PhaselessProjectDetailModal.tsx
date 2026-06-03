'use client'

import { useState } from 'react'
import { X } from 'lucide-react'
import { toast } from 'sonner'
import { Link } from '@/i18n/navigation'
import type { DispatchProjectWithoutPhases } from '@/lib/queries/useDispatch'
import { useProject, useUpdateProject } from '@/lib/queries/useProjects'
import { ProjectStatusSelect } from '@/components/features/projects/ProjectStatusSelect'

interface PhaselessProjectDetailModalProps {
  project: DispatchProjectWithoutPhases
  onClose: () => void
  onSaved?: () => void
}

export function PhaselessProjectDetailModal({
  project,
  onClose,
  onSaved,
}: PhaselessProjectDetailModalProps) {
  const { data: full, isLoading } = useProject(project.id)
  const update = useUpdateProject(project.id)

  const [title, setTitle] = useState(project.title)
  const [location, setLocation] = useState(project.location ?? '')
  const [deadline, setDeadline] = useState(
    project.deadline ? project.deadline.slice(0, 10) : '',
  )

  const trimmedTitle = title.trim()
  const isPending = update.isPending

  async function handleSave() {
    if (!trimmedTitle) {
      toast.error('O título da obra não pode ficar vazio')
      return
    }

    const changes: { title?: string; location?: string; deadline?: string } = {}
    if (trimmedTitle !== project.title) changes.title = trimmedTitle
    if (location.trim() !== (project.location ?? '')) changes.location = location.trim()
    const deadlineValue = deadline || undefined
    const prevDeadline = project.deadline ? project.deadline.slice(0, 10) : ''
    if (deadline !== prevDeadline) changes.deadline = deadlineValue

    if (Object.keys(changes).length === 0) {
      onClose()
      return
    }

    try {
      await update.mutateAsync(changes)
      toast.success('Obra atualizada')
      onSaved?.()
      onClose()
    } catch {
      toast.error('Erro ao salvar a obra')
    }
  }

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm"
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose()
      }}
    >
      <div className="mx-4 w-full max-w-lg overflow-hidden rounded-xl border border-border bg-surface shadow-2xl">
        <div className="flex items-start justify-between gap-3 border-b border-border px-5 py-4">
          <div className="min-w-0">
            <p className="text-[11px] font-medium uppercase tracking-wide text-text-secondary">
              {project.client.name}
            </p>
            <h2 className="truncate text-sm font-semibold text-text-primary">Editar obra</h2>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-text-secondary hover:bg-surface-hover"
            aria-label="Fechar"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="max-h-[70vh] space-y-4 overflow-y-auto p-5">
          <div>
            <label className="mb-1 block text-xs font-medium text-text-secondary">Título</label>
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              className="w-full rounded-input border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-medium text-text-secondary">Local</label>
            <input
              type="text"
              value={location}
              onChange={(e) => setLocation(e.target.value)}
              className="w-full rounded-input border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-medium text-text-secondary">Prazo</label>
            <input
              type="date"
              value={deadline}
              onChange={(e) => setDeadline(e.target.value)}
              className="w-full rounded-input border border-border bg-surface-hover px-3 py-2 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>

          {full && !isLoading && (
            <div>
              <label className="mb-1.5 block text-xs font-medium text-text-secondary">Status</label>
              <ProjectStatusSelect projectId={full.id} currentStatus={full.status} />
            </div>
          )}

          <p className="text-[11px] text-text-disabled">
            <Link href={`/projects/${project.id}`} className="text-accent hover:underline">
              Abrir página completa da obra
            </Link>
          </p>
        </div>

        <div className="flex gap-2 border-t border-border px-5 py-4">
          <button
            type="button"
            onClick={onClose}
            disabled={isPending}
            className="flex-1 rounded-btn border border-border px-4 py-2 text-sm text-text-secondary transition-colors hover:bg-surface-hover disabled:opacity-50"
          >
            Cancelar
          </button>
          <button
            type="button"
            onClick={handleSave}
            disabled={isPending || !trimmedTitle}
            className="flex-1 rounded-btn bg-accent px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-accent-hover disabled:opacity-50"
          >
            {isPending ? 'Salvando…' : 'Salvar'}
          </button>
        </div>
      </div>
    </div>
  )
}
