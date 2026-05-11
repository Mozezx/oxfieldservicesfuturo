'use client'

import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { CapturaLivre } from '@/components/capture/CapturaLivre'

export default function CapturePage() {
  const t = useTranslations('capture')

  return (
    <>
      <Header title={t('pageTitle')} />
      <div className="p-6">
        <CapturaLivre />
      </div>
    </>
  )
}
