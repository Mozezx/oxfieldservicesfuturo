'use client'

import { useState } from 'react'
import { useTranslations } from 'next-intl'
import { CategoryList } from '@/components/features/tools/CategoryList'
import {
  useToolCategories,
  useCreateCategory,
  useUpdateCategory,
  useDeleteCategory,
} from '@/lib/queries/useTools'

type Props = {
  listClassName?: string
}

export function ToolCategoriesManager({ listClassName }: Props) {
  const t = useTranslations('toolsPage')
  const { data: categories, isLoading } = useToolCategories()
  const createCat = useCreateCategory()
  const updateCat = useUpdateCategory()
  const deleteCat = useDeleteCategory()
  const [err, setErr] = useState('')

  return (
    <>
      {err ? <p className="text-sm text-error">{err}</p> : null}
      <CategoryList
        categories={categories}
        isLoading={isLoading}
        createPending={createCat.isPending}
        updatePending={updateCat.isPending}
        deletePending={deleteCat.isPending}
        className={listClassName}
        onCreate={async (name) => {
          setErr('')
          try {
            await createCat.mutateAsync({ name })
          } catch (e: unknown) {
            const ax = e as { response?: { data?: { message?: string } } }
            setErr(ax?.response?.data?.message ?? t('errorSave'))
          }
        }}
        onUpdate={async (id, name) => {
          setErr('')
          try {
            await updateCat.mutateAsync({ id, name })
          } catch (e: unknown) {
            const ax = e as { response?: { data?: { message?: string } } }
            setErr(ax?.response?.data?.message ?? t('errorSave'))
          }
        }}
        onDelete={async (id) => {
          setErr('')
          try {
            await deleteCat.mutateAsync(id)
          } catch (e: unknown) {
            const ax = e as { response?: { data?: { message?: string } } }
            setErr(ax?.response?.data?.message ?? t('errorDelete'))
          }
        }}
      />
    </>
  )
}
