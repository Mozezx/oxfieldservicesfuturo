'use client'

import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { ToolCategoriesManager } from '@/components/features/tools/ToolCategoriesManager'

export default function ToolCategoriesPage() {
  const t = useTranslations('toolsPage')

  return (
    <>
      <Header title={t('categoriesTitle')} />
      <div className="w-full space-y-6 px-4 py-6 sm:px-6 lg:px-8">
        <Link href="/tools" className="text-sm text-accent hover:underline">
          ← {t('back')}
        </Link>
        <PageHeader title={t('categoriesTitle')} subtitle={t('categoriesSubtitle')} />
        <ToolCategoriesManager listClassName="max-w-3xl" />
      </div>
    </>
  )
}
