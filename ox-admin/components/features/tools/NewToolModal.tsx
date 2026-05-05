'use client'

import { useTranslations } from 'next-intl'
import { useRouter } from '@/i18n/navigation'
import { Modal } from '@/components/ui/Modal'
import { ToolForm } from '@/components/features/tools/ToolForm'
import { useToolCategories, useCreateTool } from '@/lib/queries/useTools'
import { useState } from 'react'

type Props = {
  isOpen: boolean
  onClose: () => void
}

export function NewToolModal({ isOpen, onClose }: Props) {
  const t = useTranslations('toolsPage')
  const tCommon = useTranslations('common')
  const router = useRouter()
  const { data: categories, isLoading } = useToolCategories()
  const createTool = useCreateTool()
  const [err, setErr] = useState('')

  return (
    <Modal
      isOpen={isOpen}
      onClose={onClose}
      title={t('newPageTitle')}
      className="max-h-[min(90vh,40rem)] max-w-xl overflow-y-auto p-6"
    >
      {isLoading || !categories?.length ? (
        <p className="text-sm text-text-secondary">
          {!categories?.length && !isLoading ? t('emptyCategories') : tCommon('loading')}
        </p>
      ) : (
        <>
          {err ? <p className="mb-4 text-sm text-error">{err}</p> : null}
          <ToolForm
            categories={categories}
            submitLabel={t('submitCreate')}
            isPending={createTool.isPending}
            onSubmit={async (payload) => {
              setErr('')
              try {
                const tool = await createTool.mutateAsync(payload)
                onClose()
                router.push(`/tools/${tool.id}`)
              } catch (e: unknown) {
                const ax = e as { response?: { data?: { message?: string } } }
                setErr(ax?.response?.data?.message ?? t('errorSave'))
              }
            }}
          />
        </>
      )}
    </Modal>
  )
}
