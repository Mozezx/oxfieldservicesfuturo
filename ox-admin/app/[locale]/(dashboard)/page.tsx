'use client'

import { useMemo } from 'react'
import { useLocale, useTranslations } from 'next-intl'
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
import { motion, AnimatePresence } from 'framer-motion'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Badge } from '@/components/ui/Badge'
import { Table, Thead, Tbody, Th, Td } from '@/components/ui/Table'
import { TableSkeleton } from '@/components/ui/Skeleton'
import { MarketplaceKpiCard } from '@/components/features/marketplace/MarketplaceKpiCard'
import { useProjects } from '@/lib/queries/useProjects'
import { useWorkers } from '@/lib/queries/useWorkers'
import { useInvoiceStats, useInvoices } from '@/lib/queries/useInvoices'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import { cn } from '@/lib/utils/cn'


function dateLocaleFor(locale: string): string {
  if (locale === 'pt') return 'pt-PT'
  if (locale === 'nl') return 'nl-NL'
  if (locale === 'es') return 'es-ES'
  return 'en-US'
}

export default function DashboardPage() {
  const t = useTranslations('dashboard')
  const tProjects = useTranslations('projects')
  const locale = useLocale()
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

  const greeting = useMemo(() => {
    const h = new Date().getHours()
    if (h < 12) return 'Bom dia'
    if (h < 18) return 'Boa tarde'
    return 'Boa noite'
  }, [])

  const formattedDate = useMemo(
    () =>
      new Date().toLocaleDateString(dateLocaleFor(locale), {
        weekday: 'long',
        day: 'numeric',
        month: 'long',
      }),
    [locale],
  )

  const totalProjects    = projects?.length ?? 0
  const availableWorkers = workers?.filter((w) => w.available).length ?? 0
  const recentProjects   = projects?.slice(0, 5) ?? []

  const activeProjectsWithoutTeam = useMemo(() => {
    if (!projects?.length) return 0
    const excluded = new Set(['draft', 'closed'])
    return projects.filter((p) => {
      if (excluded.has(p.status)) return false
      return (p._count?.assignments ?? 0) === 0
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
      highlight: (invoiceStats?.awaitingPaymentTotal ?? 0) > 0,
    },
    {
      label: t('kpiDraftCharges'),
      value: financeLoading ? null : formatCurrency(draftTotal),
      icon: FileText,
      iconBg: 'bg-surface-hover',
      iconColor: 'text-text-secondary',
    },
  ]

  const quickActions = [
    {
      label: t('newProject'),
      icon: PlusCircle,
      href: '/projects/new' as const,
      variant: 'accent' as const,
      desc: 'Criar uma nova obra',
    },
    {
      label: t('manageWorkers'),
      icon: Users,
      href: '/workers' as const,
      variant: 'success' as const,
      desc: 'Ver equipe disponível',
    },
    {
      label: t('newCharge'),
      icon: FileText,
      href: '/invoices/new' as const,
      variant: 'neutral' as const,
      desc: 'Emitir cobrança',
    },
  ]

  return (
    <>
      <div className="border-b border-border bg-surface px-4 py-2.5 sm:px-6 sm:py-3">
        <p className="truncate text-base font-bold text-text-primary sm:text-lg">{greeting}</p>
        <p className="truncate text-xs capitalize text-text-secondary sm:text-sm">{formattedDate}</p>
      </div>
      <div className="space-y-6 p-4 sm:p-6">
        {/* KPI Cards */}
        <div className="grid grid-cols-2 items-stretch gap-4 lg:grid-cols-5">
          {kpis.map((kpi, i) => (
            <MarketplaceKpiCard
              key={kpi.label}
              label={kpi.label}
              value={kpi.value}
              icon={kpi.icon}
              iconBg={kpi.iconBg}
              iconColor={kpi.iconColor}
              isLoading={kpi.value === null}
              highlight={kpi.highlight}
              delay={i * 0.07}
            />
          ))}
        </div>

        {/* Quick Actions */}
        <div>
          <h2 className="text-base font-semibold text-text-primary mb-3">{t('quickActions')}</h2>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            {quickActions.map(({ label, icon: Icon, href, variant, desc }, i) => (
              <motion.button
                key={label}
                initial={{ opacity: 0, y: 10 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: 0.1 + i * 0.07, duration: 0.3 }}
                whileHover={{ y: -2 }}
                onClick={() => router.push(href)}
                className="group flex items-center gap-4 p-4 bg-surface border border-border rounded-card hover:border-accent/40 hover:bg-surface-hover transition-all text-left focus:outline-none focus:ring-2 focus:ring-accent/50"
              >
                <div
                  className={cn(
                    'h-10 w-10 rounded-lg flex items-center justify-center shrink-0 transition-colors',
                    variant === 'accent'  && 'bg-accent/10 group-hover:bg-accent/20',
                    variant === 'success' && 'bg-success-muted group-hover:bg-success/20',
                    variant === 'neutral' && 'bg-surface-hover',
                  )}
                >
                  <Icon
                    className={cn(
                      'h-5 w-5',
                      variant === 'accent'  && 'text-accent',
                      variant === 'success' && 'text-success',
                      variant === 'neutral' && 'text-text-secondary',
                    )}
                    aria-hidden
                  />
                </div>
                <div className="flex-1 min-w-0">
                  <p className="font-semibold text-sm text-text-primary">{label}</p>
                  <p className="text-xs text-text-muted mt-0.5">{desc}</p>
                </div>
                <ArrowRight className="h-4 w-4 text-text-muted group-hover:text-accent transition-colors shrink-0" />
              </motion.button>
            ))}
          </div>
        </div>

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
                recentProjects.map((project, i) => (
                  <motion.tr
                    key={project.id}
                    initial={{ opacity: 0, x: -8 }}
                    animate={{ opacity: 1, x: 0 }}
                    transition={{ duration: 0.2, delay: i * 0.05 }}
                    className="cursor-pointer hover:bg-surface-hover transition-colors border-b border-border last:border-0"
                    onClick={() => router.push(`/projects/${project.id}`)}
                  >
                    <Td className="font-medium">{project.title}</Td>
                    <Td className="text-text-secondary">{project.client?.name ?? '—'}</Td>
                    <Td><Badge status={project.status} /></Td>
                    <Td>{formatCurrency(Number(project.budget))}</Td>
                    <Td className="text-text-secondary">{formatDate(project.createdAt)}</Td>
                  </motion.tr>
                ))
              )}
            </Tbody>
          </Table>
        </Card>

        {/* Alert banner */}
        <AnimatePresence>
          {activeProjectsWithoutTeam > 0 && !projectsLoading && (
            <motion.div
              initial={{ opacity: 0, height: 0 }}
              animate={{ opacity: 1, height: 'auto' }}
              exit={{ opacity: 0, height: 0 }}
              transition={{ duration: 0.3 }}
            >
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
            </motion.div>
          )}
        </AnimatePresence>

      </div>
    </>
  )
}
