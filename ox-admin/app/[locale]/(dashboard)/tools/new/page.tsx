'use client'

import { useEffect } from 'react'
import { useTranslations } from 'next-intl'
import { useRouter } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'

export default function NewToolPage() {
  const router = useRouter()
  const t = useTranslations('common')
  const tTools = useTranslations('toolsPage')

  useEffect(() => {
    router.replace('/tools?newTool=1')
  }, [router])

  return (
    <>
      <Header title={tTools('newPageTitle')} />
      <div className="flex min-h-[30vh] items-center justify-center px-4">
        <p className="text-sm text-text-secondary">{t('loading')}</p>
      </div>
    </>
  )
}
