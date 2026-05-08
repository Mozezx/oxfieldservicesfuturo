'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { Card } from '@/components/ui/Card'
import { Pencil, Trash2, Loader2 } from 'lucide-react'
import type { ToolCategory } from '@/lib/queries/useTools'
import { CategoryForm } from './CategoryForm'
import { cn } from '@/lib/utils/cn'

type Props = {
  categories: ToolCategory[] | undefined
  isLoading: boolean
  onCreate: (name: string) => Promise<void>
  onUpdate: (id: string, name: string) => Promise<void>
  onDelete: (id: string) => Promise<void>
  createPending: boolean
  updatePending: boolean
  deletePending: boolean
  className?: string
}

export function CategoryList({
  categories,
  isLoading,
  onCreate,
  onUpdate,
  onDelete,
  createPending,
  updatePending,
  deletePending,
  className,
}: Props) {
  const t = useTranslations('toolsPage')
  const [editing, setEditing] = useState<ToolCategory | null>(null)

  return (
    <div className={cn('space-y-6', className)}>
      <Card>
        <h3 className="text-text-primary font-semibold mb-4">{t('addCategory')}</h3>
        <CategoryForm onSubmit={onCreate} isPending={createPending} />
      </Card>

      <Card padding={false}>
        <div className="border-b border-border px-4 py-4 sm:px-6">
          <span className="text-text-primary font-semibold">{t('categoriesTitle')}</span>
        </div>
        {isLoading ? (
          <div className="p-6 text-text-secondary text-sm">{t('loading')}</div>
        ) : !categories?.length ? (
          <div className="p-6 text-text-secondary text-sm">{t('emptyCategories')}</div>
        ) : (
          <ul className="divide-y divide-border">
            {categories.map((c) => (
              <li
                key={c.id}
                className="flex items-center justify-between gap-4 px-4 py-3 sm:px-6"
              >
                {editing?.id === c.id ? (
                  <div className="flex-1">
                    <CategoryForm
                      initial={c}
                      isPending={updatePending}
                      onCancel={() => setEditing(null)}
                      onSubmit={async (name) => {
                        await onUpdate(c.id, name)
                        setEditing(null)
                      }}
                    />
                  </div>
                ) : (
                  <>
                    <span className="text-text-primary text-sm font-medium">{c.name}</span>
                    <div className="flex gap-1">
                      <button
                        type="button"
                        onClick={() => setEditing(c)}
                        className="p-2 text-text-secondary hover:text-accent"
                        aria-label={t('editCategory')}
                      >
                        <Pencil className="w-4 h-4" />
                      </button>
                      <button
                        type="button"
                        onClick={() => onDelete(c.id)}
                        disabled={deletePending}
                        className="p-2 text-text-secondary hover:text-error disabled:opacity-40"
                        aria-label={t('deleteCategory')}
                      >
                        {deletePending ? <Loader2 className="w-4 h-4 animate-spin" /> : <Trash2 className="w-4 h-4" />}
                      </button>
                    </div>
                  </>
                )}
              </li>
            ))}
          </ul>
        )}
      </Card>
    </div>
  )
}
