'use client'

import { useParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { ArrowLeft, ExternalLink } from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  useInvoice,
  useCommunicateInvoiceAt,
  usePullInvoiceFiscalPdf,
} from '@/lib/queries/useInvoices'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import toast from 'react-hot-toast'

export default function InvoiceDetailPage() {
  const { id } = useParams<{ id: string }>()
  const t = useTranslations('invoices.detail')
  const { data: inv, isLoading, isError } = useInvoice(id)
  const communicateMut = useCommunicateInvoiceAt()
  const pullPdfMut = usePullInvoiceFiscalPdf()

  function fiscalStatusLabel(s: string | null | undefined): string {
    if (s === 'sent_at') return t('fiscalStatusSentAt')
    if (s === 'pending') return t('fiscalStatusPending')
    if (s === 'error') return t('fiscalStatusError')
    return t('fiscalStatusUnknown')
  }

  if (isLoading) {
    return (
      <>
        <Header title={t('loadingTitle')} />
        <div className="p-6 space-y-4 max-w-3xl">
          <Skeleton className="h-8 w-48" />
          <Skeleton className="h-40 w-full" />
        </div>
      </>
    )
  }

  if (isError || !inv) {
    return (
      <>
        <Header title={t('errorTitle')} />
        <div className="p-6">
          <p className="text-text-secondary">{t('notFound')}</p>
          <Link href="/invoices" className="text-accent text-sm mt-4 inline-block">
            ← {t('backList')}
          </Link>
        </div>
      </>
    )
  }

  return (
    <>
      <Header title={`${inv.number}`} />
      <div className="p-6 max-w-3xl space-y-6">
        <Link
          href="/invoices"
          className="inline-flex items-center gap-2 text-text-secondary hover:text-text-primary text-sm"
        >
          <ArrowLeft className="w-4 h-4" /> {t('backList')}
        </Link>

        <div className="flex flex-wrap items-center gap-3">
          <h1 className="text-xl font-semibold text-text-primary">{inv.number}</h1>
          <Badge status={inv.status} />
        </div>

        <Card className="p-6 space-y-3">
          <p className="text-sm text-text-secondary">{inv.project.title}</p>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 text-sm">
            <div>
              <span className="text-text-secondary">{t('client')}</span>
              <p className="font-medium">{inv.clientName}</p>
              <p className="text-text-secondary">{inv.clientEmail}</p>
            </div>
            {inv.phase && (
              <div>
                <span className="text-text-secondary">{t('phase')}</span>
                <p className="font-medium">
                  {inv.phase.order}. {inv.phase.name}
                </p>
              </div>
            )}
          </div>
          {inv.dueDate && (
            <p className="text-sm">
              <span className="text-text-secondary">{t('due')}</span>{' '}
              {formatDate(inv.dueDate)}
            </p>
          )}
          {inv.notes && (
            <p className="text-sm border-t border-border pt-3 mt-3">
              <span className="text-text-secondary">{t('notes')}</span>
              <span className="block mt-1 whitespace-pre-wrap">{inv.notes}</span>
            </p>
          )}
          <div className="flex flex-wrap gap-3 text-sm border-t border-border pt-3 mt-3">
            <div>
              <span className="text-text-secondary">{t('country')}: </span>
              <span className="font-medium text-text-primary">
                {inv.clientCountry || 'PT'}
              </span>
            </div>
            <div>
              <span className="text-text-secondary">{t('clientType')}: </span>
              <span className="font-medium text-text-primary">
                {inv.clientIsBusiness ? t('business') : t('consumer')}
              </span>
            </div>
            {inv.clientCountry && inv.clientCountry !== 'PT' && inv.clientIsBusiness && (
              <div>
                <span className="text-text-secondary">VIES: </span>
                <span
                  className={
                    inv.vatValid === true
                      ? 'text-success font-medium'
                      : inv.vatValid === false
                        ? 'text-error font-medium'
                        : 'text-text-muted'
                  }
                >
                  {inv.vatValid === true
                    ? t('viesValid')
                    : inv.vatValid === false
                      ? t('viesInvalid')
                      : t('viesUnchecked')}
                </span>
                {inv.vatValidationName && (
                  <span className="text-text-muted ml-1">
                    ({inv.vatValidationName})
                  </span>
                )}
              </div>
            )}
          </div>
        </Card>

        <Card className="p-6">
          <h2 className="font-semibold text-text-primary mb-3">{t('lines')}</h2>
          <table className="w-full text-sm">
            <thead>
              <tr className="text-left text-text-secondary border-b border-border">
                <th className="pb-2 font-medium">{t('colDesc')}</th>
                <th className="pb-2 font-medium text-right">{t('colQty')}</th>
                <th className="pb-2 font-medium text-right">{t('colUnit')}</th>
                <th className="pb-2 font-medium text-right">{t('colTotal')}</th>
              </tr>
            </thead>
            <tbody>
              {inv.items.map((it) => (
                <tr key={it.id} className="border-b border-border/60">
                  <td className="py-2 pr-2">{it.description}</td>
                  <td className="py-2 text-right tabular-nums">{it.quantity}</td>
                  <td className="py-2 text-right tabular-nums">
                    {formatCurrency(it.unitPrice)}
                  </td>
                  <td className="py-2 text-right tabular-nums font-medium">
                    {formatCurrency(it.total)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <div className="mt-4 space-y-1 text-sm border-t border-border pt-4">
            <div className="flex justify-between">
              <span className="text-text-secondary">{t('subtotal')}</span>
              <span>{formatCurrency(inv.subtotal)}</span>
            </div>
            {inv.feeModel === 'ABSORBED' ? (
              <>
                <div className="flex justify-between">
                  <span className="text-text-secondary">
                    {t('feeAbsorbed', { pct: inv.feePercent })}
                  </span>
                  <span>{formatCurrency(inv.feeAmount)}</span>
                </div>
                <p className="text-xs text-text-muted">{t('feeAbsorbedHint')}</p>
              </>
            ) : (
              <div className="flex justify-between">
                <span className="text-text-secondary">
                  {t('fee', { pct: inv.feePercent })}
                </span>
                <span>{formatCurrency(inv.feeAmount)}</span>
              </div>
            )}
            <div className="flex justify-between text-base font-semibold pt-2">
              <span>{t('total')}</span>
              <span className="text-accent">{formatCurrency(inv.totalAmount)}</span>
            </div>
          </div>
        </Card>

        {inv.status === 'paid' && inv.paidAt && (
          <Card className="p-6 bg-success-muted/30 border-success/20">
            <h2 className="font-semibold text-text-primary mb-2">{t('receiptTitle')}</h2>
            <p className="text-sm text-text-secondary mb-1">
              {t('paidAtLabel')}{' '}
              <span className="font-medium text-text-primary">
                {formatDate(inv.paidAt)}
              </span>
            </p>
            <p className="text-lg font-bold text-success">{formatCurrency(inv.totalAmount)}</p>
          </Card>
        )}

        {(inv.toconlineDocNumber ||
          inv.toconlineStatus ||
          inv.toconlinePdfUrl ||
          inv.toconlineDocId) && (
          <Card className="p-6 space-y-3">
            <h2 className="font-semibold text-text-primary">{t('fiscalTitle')}</h2>
            {inv.toconlineDocNumber && (
              <p className="text-sm">
                <span className="text-text-secondary">{t('fiscalNumber')}: </span>
                <span className="font-medium text-text-primary">{inv.toconlineDocNumber}</span>
              </p>
            )}
            <p className="text-sm">
              <span className="text-text-secondary">{t('fiscalStatus')}: </span>
              <span
                className={
                  inv.toconlineStatus === 'sent_at'
                    ? 'text-success font-medium'
                    : inv.toconlineStatus === 'error'
                      ? 'text-error font-medium'
                      : 'text-text-primary'
                }
              >
                {fiscalStatusLabel(inv.toconlineStatus)}
              </span>
            </p>
            <div className="flex flex-wrap gap-2 pt-1">
              {inv.toconlinePdfUrl && (
                <a href={inv.toconlinePdfUrl} target="_blank" rel="noopener noreferrer">
                  <Button variant="secondary" type="button">
                    {t('downloadFiscalPdf')} <ExternalLink className="w-4 h-4 inline ml-1" />
                  </Button>
                </a>
              )}
              {inv.toconlineDocId != null && inv.toconlineDocId !== '' && (
                <>
                  <Button
                    variant="secondary"
                    type="button"
                    disabled={pullPdfMut.isPending}
                    onClick={async () => {
                      try {
                        const res = await pullPdfMut.mutateAsync(inv.id)
                        if (res.ok) {
                          toast.success(t('toastPullPdfOk'))
                          if (res.pdfUrl) window.open(res.pdfUrl, '_blank', 'noopener,noreferrer')
                        } else {
                          toast.error(res.message || t('toastPullPdfErr'))
                        }
                      } catch {
                        toast.error(t('toastPullPdfErr'))
                      }
                    }}
                  >
                    {t('pullFiscalPdf')}
                  </Button>
                  <Button
                    variant="secondary"
                    type="button"
                    disabled={communicateMut.isPending}
                    onClick={async () => {
                      try {
                        const res = await communicateMut.mutateAsync(inv.id)
                        if (res.ok) toast.success(t('toastCommunicateOk'))
                        else toast.error(res.message || t('toastCommunicateErr'))
                      } catch {
                        toast.error(t('toastCommunicateErr'))
                      }
                    }}
                  >
                    {t('retryCommunicateAt')}
                  </Button>
                </>
              )}
            </div>
          </Card>
        )}

        {inv.stripePaymentLinkUrl && inv.status !== 'paid' && (
          <Card className="p-6">
            <p className="text-sm text-text-secondary mb-3">{t('payLinkHint')}</p>
            <a
              href={inv.stripePaymentLinkUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-2 text-accent font-medium text-sm hover:underline"
            >
              {t('openPayLink')} <ExternalLink className="w-4 h-4" />
            </a>
          </Card>
        )}

        {inv.status === 'draft' && (
          <div className="flex gap-3">
            <Link href={`/invoices/${inv.id}/edit`}>
              <Button variant="secondary">{t('editDraft')}</Button>
            </Link>
          </div>
        )}
      </div>
    </>
  )
}
