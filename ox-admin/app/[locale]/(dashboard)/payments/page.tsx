'use client'

import { useMemo } from 'react'
import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Skeleton } from '@/components/ui/Skeleton'
import { Table, Thead, Tbody, Th, Td, Tr } from '@/components/ui/Table'
import { TableSkeleton } from '@/components/ui/Skeleton'
import { PaymentsChart } from '@/components/features/payments/PaymentsChart'
import { useInvoices, useInvoiceStats } from '@/lib/queries/useInvoices'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import { TrendingUp, Layers } from 'lucide-react'

export default function PaymentsPage() {
  const t = useTranslations('payments')
  const { data: invoices, isLoading: invoicesLoading } = useInvoices()
  const { data: stats, isLoading: statsLoading } = useInvoiceStats()

  const paidRows = useMemo(
    () =>
      (invoices ?? [])
        .filter((i) => i.status === 'paid')
        .sort((a, b) => {
          const da = a.paidAt ? new Date(a.paidAt).getTime() : 0
          const db = b.paidAt ? new Date(b.paidAt).getTime() : 0
          return db - da
        }),
    [invoices],
  )

  const kpis = [
    {
      labelKey: 'kpiReceivedMonth' as const,
      value: stats?.paidThisMonthTotal ?? 0,
      icon: TrendingUp,
    },
    {
      labelKey: 'kpiProcessingVolume' as const,
      value: stats?.outstandingTotal ?? 0,
      icon: Layers,
    },
  ]

  return (
    <>
      <Header title={t('title')} />
      <div className="p-6 space-y-6">
        <PageHeader title={t('title')} subtitle={t('subtitle')} />

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          {kpis.map(({ labelKey, value, icon: Icon }) => (
            <Card key={labelKey}>
              <div className="flex items-start justify-between">
                <div>
                  <p className="text-text-secondary text-sm mb-1">{t(labelKey)}</p>
                  {statsLoading
                    ? <Skeleton className="h-8 w-32 mt-1" />
                    : <p className="text-text-primary text-2xl font-bold">{formatCurrency(value)}</p>}
                </div>
                <div className="w-10 h-10 bg-accent/10 rounded-lg flex items-center justify-center">
                  <Icon className="w-5 h-5 text-accent" />
                </div>
              </div>
            </Card>
          ))}
        </div>

        <Card>
          <h3 className="text-text-primary font-semibold mb-4">{t('chartTitle')}</h3>
          {statsLoading ? (
            <Skeleton className="h-[300px] w-full rounded-lg" />
          ) : (
            <PaymentsChart data={stats?.weeklyData ?? []} />
          )}
        </Card>

        <Card padding={false}>
          <div className="p-4 border-b border-border">
            <h3 className="text-text-primary font-semibold">{t('transactions')}</h3>
          </div>
          <Table>
            <Thead>
              <tr>
                <Th>{t('colProject')}</Th>
                <Th>{t('colClient')}</Th>
                <Th>{t('colInvoice')}</Th>
                <Th>{t('colAmount')}</Th>
                <Th>{t('colStatus')}</Th>
                <Th>{t('colDate')}</Th>
              </tr>
            </Thead>
            <Tbody>
              {invoicesLoading ? (
                <TableSkeleton rows={5} cols={6} />
              ) : paidRows.length === 0 ? (
                <tr>
                  <td colSpan={6} className="text-center py-12 text-text-secondary">
                    {t('empty')}
                  </td>
                </tr>
              ) : (
                paidRows.map((inv) => (
                  <Tr key={inv.id}>
                    <Td>{inv.project.title}</Td>
                    <Td className="text-text-secondary">{inv.clientName}</Td>
                    <Td className="font-medium">{inv.number}</Td>
                    <Td className="font-medium text-accent">{formatCurrency(inv.totalAmount)}</Td>
                    <Td>
                      <Badge status="paid" />
                    </Td>
                    <Td className="text-text-secondary">
                      {inv.paidAt ? formatDate(inv.paidAt) : '—'}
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
