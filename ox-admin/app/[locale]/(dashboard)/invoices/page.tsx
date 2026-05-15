'use client'

import { useMemo } from 'react'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Table, Thead, Tbody, Th, Td, Tr } from '@/components/ui/Table'
import { TableSkeleton } from '@/components/ui/Skeleton'
import {
  useInvoices,
  useSendInvoice,
  useCancelInvoice,
  type InvoiceListRow,
} from '@/lib/queries/useInvoices'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import toast from 'react-hot-toast'
import { Plus } from 'lucide-react'
import { isAxiosError } from 'axios'

export default function InvoicesPage() {
  const t = useTranslations('invoices')
  const { data: rows, isLoading } = useInvoices()

  const summary = useMemo(() => {
    const list = rows ?? []
    let total = 0
    let paid = 0
    let awaiting = 0
    let overdue = 0
    for (const r of list) {
      if (r.status === 'cancelled') continue
      total += r.totalAmount
      if (r.status === 'paid') paid += r.totalAmount
      else if (r.status === 'sent') awaiting += r.totalAmount
      else if (r.status === 'overdue') overdue += r.totalAmount
    }
    return { total, paid, awaiting, overdue }
  }, [rows])
  const sendMut = useSendInvoice()
  const cancelMut = useCancelInvoice()

  function toastMutationError(e: unknown) {
    if (isAxiosError(e)) {
      const message = (e.response?.data as { message?: unknown } | undefined)?.message
      if (typeof message === 'string' && message.trim()) {
        toast.error(message)
        return
      }
    }
    toast.error(t('toastError'))
  }

  function handleSend(row: InvoiceListRow) {
    sendMut.mutate(
      { id: row.id },
      {
        onSuccess: () => toast.success(t('toastSent')),
        onError: toastMutationError,
      },
    )
  }

  function handleResend(row: InvoiceListRow) {
    sendMut.mutate(
      { id: row.id, resendEmail: true },
      {
        onSuccess: () => toast.success(t('toastResent')),
        onError: toastMutationError,
      },
    )
  }

  function handleCancel(row: InvoiceListRow) {
    if (!confirm(t('confirmCancel'))) return
    cancelMut.mutate(row.id, {
      onSuccess: () => toast.success(t('toastCancelled')),
      onError: () => toast.error(t('toastError')),
    })
  }

  return (
    <>
      <Header title={t('title')} />
      <div className="p-6 space-y-6">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <PageHeader title={t('title')} subtitle={t('subtitle')} />
          <Link href="/invoices/new">
            <Button className="shrink-0">
              <Plus className="w-4 h-4 mr-2" />
              {t('newInvoice')}
            </Button>
          </Link>
        </div>

        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          {[
            { label: t('summaryTotal'), value: summary.total },
            { label: t('summaryPaid'), value: summary.paid },
            { label: t('summaryAwaiting'), value: summary.awaiting },
            { label: t('summaryOverdue'), value: summary.overdue },
          ].map(({ label, value }) => (
            <Card key={label}>
              <p className="text-sm text-text-secondary mb-1">{label}</p>
              {isLoading ? (
                <div className="h-8 w-28 animate-pulse rounded bg-surface-hover mt-1" />
              ) : (
                <p className="text-xl font-bold text-text-primary">{formatCurrency(value)}</p>
              )}
            </Card>
          ))}
        </div>

        <Card padding={false}>
          <Table>
            <Thead>
              <tr>
                <Th>{t('colNumber')}</Th>
                <Th>{t('colProject')}</Th>
                <Th>{t('colClient')}</Th>
                <Th>{t('colAmount')}</Th>
                <Th>{t('colStatus')}</Th>
                <Th>{t('colDue')}</Th>
                <Th>{t('colActions')}</Th>
              </tr>
            </Thead>
            <Tbody>
              {isLoading ? (
                <TableSkeleton rows={6} cols={7} />
              ) : rows?.length === 0 ? (
                <tr>
                  <td colSpan={7} className="text-center py-12 text-text-secondary">
                    {t('empty')}
                  </td>
                </tr>
              ) : (
                rows?.map((row) => (
                  <Tr key={row.id}>
                    <Td className="font-medium">
                      <Link
                        href={`/invoices/${row.id}`}
                        className="text-accent hover:underline focus:outline-none focus-visible:ring-2 focus-visible:ring-accent rounded-sm"
                      >
                        {row.number}
                      </Link>
                    </Td>
                    <Td>{row.project.title}</Td>
                    <Td>
                      <div className="max-w-[180px]">
                        <p className="truncate font-medium">{row.clientName}</p>
                        <p className="truncate text-xs text-text-secondary">
                          {row.clientEmail}
                        </p>
                      </div>
                    </Td>
                    <Td className="font-medium text-accent whitespace-nowrap">
                      {formatCurrency(row.totalAmount)}
                    </Td>
                    <Td>
                      <Badge status={row.status} />
                    </Td>
                    <Td className="text-text-secondary whitespace-nowrap">
                      {row.dueDate ? formatDate(row.dueDate) : '—'}
                    </Td>
                    <Td>
                      <InvoiceRowActions
                        row={row}
                        onSend={() => handleSend(row)}
                        onResend={() => handleResend(row)}
                        onCancel={() => handleCancel(row)}
                        busy={sendMut.isPending || cancelMut.isPending}
                      />
                    </Td>
                  </Tr>
                ))
              )}
            </Tbody>
          </Table>
        </Card>
      </div>
    </>
  )
}

function InvoiceRowActions({
  row,
  onSend,
  onResend,
  onCancel,
  busy,
}: {
  row: InvoiceListRow
  onSend: () => void
  onResend: () => void
  onCancel: () => void
  busy: boolean
}) {
  const t = useTranslations('invoices.actions')
  const tRoot = useTranslations('invoices')

  async function copyPayLink() {
    const url = row.stripePaymentLinkUrl?.trim()
    if (!url) {
      toast.error(t('toastNoLink'))
      return
    }
    try {
      await navigator.clipboard.writeText(url)
      toast.success(t('toastCopied'))
    } catch {
      toast.error(tRoot('toastError'))
    }
  }

  if (row.status === 'draft') {
    return (
      <div className="flex flex-wrap gap-1">
        <Link href={`/invoices/${row.id}/edit`}>
          <Button variant="ghost" size="sm" disabled={busy}>
            {t('edit')}
          </Button>
        </Link>
        <Button variant="secondary" size="sm" disabled={busy} onClick={onSend}>
          {t('send')}
        </Button>
        <Button variant="ghost" size="sm" disabled={busy} onClick={onCancel}>
          {t('cancel')}
        </Button>
      </div>
    )
  }

  if (row.status === 'sent' || row.status === 'overdue') {
    return (
      <div className="flex flex-wrap gap-1">
        <Link href={`/invoices/${row.id}`}>
          <Button variant="ghost" size="sm" type="button">
            {t('details')}
          </Button>
        </Link>
        <Button variant="ghost" size="sm" disabled={busy} onClick={() => void copyPayLink()}>
          {t('copyLink')}
        </Button>
        <Button variant="secondary" size="sm" disabled={busy} onClick={onResend}>
          {t('resend')}
        </Button>
        <Button variant="ghost" size="sm" disabled={busy} onClick={onCancel}>
          {t('cancel')}
        </Button>
      </div>
    )
  }

  if (row.status === 'paid') {
    return (
      <Link href={`/invoices/${row.id}`}>
        <Button variant="ghost" size="sm">
          {t('receipt')}
        </Button>
      </Link>
    )
  }

  if (row.status === 'cancelled') {
    return <span className="text-xs text-text-disabled">—</span>
  }

  return null
}
