'use client'

import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { SettingsNav } from '@/components/features/settings/SettingsNav'

export default function SettingsLayout({ children }: { children: React.ReactNode }) {
  const t = useTranslations('settings')

  return (
    <>
      <Header title={t('title')} />
      <div className="mx-auto max-w-6xl space-y-6 p-4 sm:p-6">
        <SettingsNav />
        {children}
      </div>
    </>
  )
}
