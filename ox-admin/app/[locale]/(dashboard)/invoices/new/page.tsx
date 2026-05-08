'use client'

import { Suspense } from 'react'
import { useSearchParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { ArrowLeft } from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { CreateInvoiceForm } from '@/components/features/invoices/CreateInvoiceForm'

function NewInvoiceContent() {
  const t = useTranslations('invoices')
  const searchParams = useSearchParams()
  const projectId = searchParams.get('project') ?? undefined
  const phaseId = searchParams.get('phase') ?? undefined

  return (
    <div className="p-6">
      <Link
        href="/invoices"
        className="inline-flex items-center gap-2 text-text-secondary hover:text-text-primary text-sm mb-6"
      >
        <ArrowLeft className="w-4 h-4" /> {t('back')}
      </Link>
      <CreateInvoiceForm defaultProjectId={projectId} defaultPhaseId={phaseId} />
    </div>
  )
}

export default function NewInvoicePage() {
  const t = useTranslations('invoices')

  return (
    <>
      <Header title={t('newTitle')} />
      <Suspense
        fallback={
          <div className="p-6 text-text-secondary text-sm">{t('form.loading')}</div>
        }
      >
        <NewInvoiceContent />
      </Suspense>
    </>
  )
}
