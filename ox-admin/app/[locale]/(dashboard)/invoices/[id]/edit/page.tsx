'use client'

import { useParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { ArrowLeft } from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { CreateInvoiceForm } from '@/components/features/invoices/CreateInvoiceForm'

export default function EditInvoicePage() {
  const { id } = useParams<{ id: string }>()
  const t = useTranslations('invoices')

  return (
    <>
      <Header title={t('editTitle')} />
      <div className="p-6">
        <Link
          href={`/invoices/${id}`}
          className="inline-flex items-center gap-2 text-text-secondary hover:text-text-primary text-sm mb-6"
        >
          <ArrowLeft className="w-4 h-4" /> {t('back')}
        </Link>
        <CreateInvoiceForm invoiceId={id} />
      </div>
    </>
  )
}
