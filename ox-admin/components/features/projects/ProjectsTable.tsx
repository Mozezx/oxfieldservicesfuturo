'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { useRouter } from '@/i18n/navigation'
import { Pencil, Trash2 } from 'lucide-react'
import { Table, Thead, Tbody, Th, Td, Tr } from '@/components/ui/Table'
import { TableSkeleton } from '@/components/ui/Skeleton'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { DeleteProjectModal } from '@/components/features/projects/DeleteProjectModal'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { useUpdateProject, type Project } from '@/lib/queries/useProjects'

interface ProjectsTableProps {
  projects?: Project[]
  isLoading?: boolean
}

export function ProjectsTable({ projects, isLoading }: ProjectsTableProps) {
  const t = useTranslations('projects')
  const tTable = useTranslations('projects.table')
  const tCommon = useTranslations('common')
  const router = useRouter()
  const { data: me } = useAuthMe()
  const isAdmin = me?.role === 'admin'
  const [toDelete, setToDelete] = useState<Project | null>(null)

  return (
    <>
      <Table>
        <Thead>
          <tr>
            <Th>{tTable('num')}</Th>
            <Th>{tTable('title')}</Th>
            <Th>{tTable('client')}</Th>
            <Th>{tTable('status')}</Th>
            <Th>{tTable('value')}</Th>
            <Th>{tTable('date')}</Th>
            <Th>{tTable('actions')}</Th>
          </tr>
        </Thead>
        <Tbody>
          {isLoading ? (
            <TableSkeleton rows={5} cols={7} />
          ) : projects?.length === 0 ? (
            <tr>
              <td colSpan={7} className="text-center py-12 text-text-secondary">
                {tTable('empty')}
              </td>
            </tr>
          ) : (
            projects?.map((project, index) => (
              <Tr key={project.id} onClick={() => router.push(`/projects/${project.id}`)}>
                <Td className="text-text-secondary">{index + 1}</Td>
                <Td><InlineTitleCell project={project} isAdmin={isAdmin} /></Td>
                <Td className="text-text-secondary">{project.client?.name ?? '—'}</Td>
                <Td><Badge status={project.status} /></Td>
                <Td>{formatCurrency(Number(project.budget))}</Td>
                <Td className="text-text-secondary">{formatDate(project.createdAt)}</Td>
                <Td>
                  <div className="flex items-center gap-1">
                    <Button
                      variant="ghost"
                      size="sm"
                      onClick={(e) => { e.stopPropagation(); router.push(`/projects/${project.id}`) }}
                    >
                      {tCommon('view')}
                    </Button>
                    {isAdmin && (
                      <button
                        type="button"
                        title={t('delete.title')}
                        aria-label={t('delete.title')}
                        onClick={(e) => { e.stopPropagation(); setToDelete(project) }}
                        className="rounded-btn p-1.5 text-text-muted transition-colors hover:bg-error-muted hover:text-error focus:outline-none focus:ring-2 focus:ring-error/40"
                      >
                        <Trash2 className="h-4 w-4" />
                      </button>
                    )}
                  </div>
                </Td>
              </Tr>
            ))
          )}
        </Tbody>
      </Table>

      <DeleteProjectModal
        project={toDelete}
        isOpen={!!toDelete}
        onClose={() => setToDelete(null)}
      />
    </>
  )
}

function InlineTitleCell({ project, isAdmin }: { project: Project; isAdmin: boolean }) {
  const [editing, setEditing] = useState(false)
  const [value, setValue] = useState(project.title)
  const update = useUpdateProject(project.id)

  function save() {
    const trimmed = value.trim()
    if (!trimmed || trimmed === project.title) {
      setValue(project.title)
      setEditing(false)
      return
    }
    update.mutate(
      { title: trimmed },
      {
        onSuccess: () => setEditing(false),
        onError: () => { setValue(project.title); setEditing(false) },
      },
    )
  }

  if (editing) {
    return (
      <input
        autoFocus
        value={value}
        onChange={(e) => setValue(e.target.value)}
        onBlur={save}
        onKeyDown={(e) => {
          if (e.key === 'Enter') save()
          if (e.key === 'Escape') { setValue(project.title); setEditing(false) }
        }}
        onClick={(e) => e.stopPropagation()}
        className="w-full rounded border border-accent bg-surface-hover px-2 py-0.5 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent"
      />
    )
  }

  return (
    <div className="group/title flex items-center gap-1.5">
      <span className="font-medium">{project.title}</span>
      {isAdmin && (
        <button
          type="button"
          title="Renomear obra"
          onClick={(e) => { e.stopPropagation(); setValue(project.title); setEditing(true) }}
          className="shrink-0 rounded p-0.5 text-text-muted opacity-0 transition-opacity hover:bg-surface-hover hover:text-text-primary group-hover/title:opacity-100"
        >
          <Pencil className="h-3 w-3" />
        </button>
      )}
    </div>
  )
}
