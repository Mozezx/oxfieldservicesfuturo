'use client'

import { useMemo } from 'react'
import { useTranslations } from 'next-intl'
import { useRouter } from '@/i18n/navigation'
import {
  Briefcase,
  Users,
  PlusCircle,
  ArrowRight,
  TrendingUp,
  Hourglass,
  FileText,
  AlertTriangle,
} from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Badge } from '@/components/ui/Badge'
import { Table, Thead, Tbody, Th, Td, Tr } from '@/components/ui/Table'
import { TableSkeleton } from '@/components/ui/Skeleton'
import { useProjects } from '@/lib/queries/useProjects'
import { useWorkers } from '@/lib/queries/useWorkers'
import { useInvoiceStats, useInvoices } from '@/lib/queries/useInvoices'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import { CapturaLivre } from '@/components/capture/CapturaLivre'

export default function DashboardPage() {
  const t = useTranslations('dashboard')
  const tNav = useTranslations('nav')
  const tProjects = useTranslations('projects')
  const router = useRouter()

  const { data: projects, isLoading: projectsLoading } = useProjects()
  const { data: workers, isLoading: workersLoading } = useWorkers()
  const { data: invoiceStats, isLoading: invoiceStatsLoading } = useInvoiceStats()
  const { data: invoices, isLoading: invoicesLoading } = useInvoices()

  const financeLoading = invoiceStatsLoading || invoicesLoading

  const draftTotal = useMemo(
    () =>
      invoices?.filter((i) => i.status === 'draft').reduce((s, i) => s + i.totalAmount, 0) ?? 0,
    [invoices],
  )

  const totalProjects = projects?.length ?? 0
  const availableWorkers = workers?.filter((w) => w.available).length ?? 0
  const recentProjects = projects?.slice(0, 5) ?? []

  const activeProjectsWithoutTeam = useMemo(() => {
    if (!projects?.length) return 0
    const excluded = new Set(['draft', 'closed'])
    return projects.filter((p) => {
      if (excluded.has(p.status)) return false
      const n = p._count?.assignments ?? 0
      return n === 0
    }).length
  }, [projects])

  const kpis = [
    {
      label: t('kpiTotalProjects'),
      value: projectsLoading ? null : String(totalProjects),
      icon: Briefcase,
      iconBg: 'bg-accent/10',
      iconColor: 'text-accent',
    },
    {
      label: t('kpiAvailableWorkers'),
      value: workersLoading ? null : String(availableWorkers),
      icon: Users,
      iconBg: 'bg-success-muted',
      iconColor: 'text-success',
    },
    {
      label: t('kpiInvoicedPaidMonth'),
      value: financeLoading ? null : formatCurrency(invoiceStats?.paidThisMonthTotal ?? 0),
      icon: TrendingUp,
      iconBg: 'bg-accent/10',
      iconColor: 'text-accent',
    },
    {
      label: t('kpiAwaitingPayment'),
      value: financeLoading ? null : formatCurrency(invoiceStats?.awaitingPaymentTotal ?? 0),
      icon: Hourglass,
      iconBg: 'bg-warning-muted',
      iconColor: 'text-warning',
    },
    {
      label: t('kpiDraftCharges'),
      value: financeLoading ? null : formatCurrency(draftTotal),
      icon: FileText,
      iconBg: 'bg-surface-hover',
      iconColor: 'text-text-secondary',
    },
  ]

  return (
    <>
      <Header title={t('title')} />
      <div className="p-6 space-y-6">

        {/* KPI Cards */}
        <div className="grid grid-cols-2 gap-4 lg:grid-cols-5">
          {kpis.map(({ label, value, icon: Icon, iconBg, iconColor }) => (
            <Card key={label}>
              <div className="flex items-start justify-between">
                <div className="min-w-0 flex-1">
                  <p className="text-sm text-text-secondary mb-1">{label}</p>
                  {value === null ? (
                    <div className="h-8 w-24 animate-pulse rounded bg-surface-hover mt-1" />
                  ) : (
                    <p className="text-2xl font-bold text-text-primary">{value}</p>
                  )}
                </div>
                <div className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-lg ${iconBg}`}>
                  <Icon className={`h-5 w-5 ${iconColor}`} aria-hidden />
                </div>
              </div>
            </Card>
          ))}
        </div>

        {activeProjectsWithoutTeam > 0 && !projectsLoading && (
          <Card className="border-warning/40 bg-warning-muted/50">
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
              <div className="flex items-start gap-3">
                <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-lg bg-warning/15">
                  <AlertTriangle className="h-5 w-5 text-warning" aria-hidden />
                </div>
                <div>
                  <p className="font-semibold text-text-primary">
                    {t('alertNoWorkersTitle', { count: activeProjectsWithoutTeam })}
                  </p>
                  <p className="text-sm text-text-secondary mt-0.5">
                    {t('alertNoWorkersHint')}
                  </p>
                </div>
              </div>
              <Button variant="secondary" size="sm" onClick={() => router.push('/projects')}>
                {t('alertNoWorkersCta')}
                <ArrowRight className="h-3.5 w-3.5" aria-hidden />
              </Button>
            </div>
          </Card>
        )}

        <CapturaLivre />

        {/* Recent Projects */}
        <Card padding={false}>
          <div className="flex items-center justify-between px-6 py-4 border-b border-border">
            <h2 className="text-base font-semibold text-text-primary">{t('recentProjects')}</h2>
            <Button variant="ghost" size="sm" onClick={() => router.push('/projects')}>
              {t('viewAll')}
              <ArrowRight className="h-3.5 w-3.5" aria-hidden />
            </Button>
          </div>
          <Table>
            <Thead>
              <tr>
                <Th>{tProjects('table.title')}</Th>
                <Th>{tProjects('table.client')}</Th>
                <Th>{tProjects('table.status')}</Th>
                <Th>{tProjects('table.value')}</Th>
                <Th>{tProjects('table.date')}</Th>
              </tr>
            </Thead>
            <Tbody>
              {projectsLoading ? (
                <TableSkeleton rows={5} cols={5} />
              ) : recentProjects.length === 0 ? (
                <tr>
                  <td colSpan={5} className="py-12 text-center text-text-secondary text-sm">
                    {t('noProjects')}
                  </td>
                </tr>
              ) : (
                recentProjects.map((project) => (
                  <Tr key={project.id} onClick={() => router.push(`/projects/${project.id}`)}>
                    <Td className="font-medium">{project.title}</Td>
                    <Td className="text-text-secondary">{project.client?.name ?? '—'}</Td>
                    <Td><Badge status={project.status} /></Td>
                    <Td>{formatCurrency(Number(project.budget))}</Td>
                    <Td className="text-text-secondary">{formatDate(project.createdAt)}</Td>
                  </Tr>
                ))
              )}
            </Tbody>
          </Table>
        </Card>

        {/* Quick Actions */}
        <div>
          <h2 className="text-base font-semibold text-text-primary mb-3">{t('quickActions')}</h2>
          <div className="flex flex-wrap gap-3">
            <Button variant="primary" size="md" onClick={() => router.push('/projects/new')}>
              <PlusCircle className="h-4 w-4" aria-hidden />
              {t('newProject')}
            </Button>
            <Button variant="secondary" size="md" onClick={() => router.push('/workers')}>
              <Users className="h-4 w-4" aria-hidden />
              {t('manageWorkers')}
            </Button>
            <Button variant="ghost" size="md" onClick={() => router.push('/invoices/new')}>
              <FileText className="h-4 w-4" aria-hidden />
              {t('newCharge')}
            </Button>
          </div>
        </div>

      </div>
    </>
  )
}
