'use client'

import { useState, useEffect, Suspense } from 'react'
import { useSearchParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { PageHeader } from '@/components/layout/PageHeader'
import { Card } from '@/components/ui/Card'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Input'
import { ProjectsTable } from '@/components/features/projects/ProjectsTable'
import { useProjects } from '@/lib/queries/useProjects'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { Download, PlusCircle } from 'lucide-react'

function ProjectsPageInner() {
  const t = useTranslations('projects')
  const tCommon = useTranslations('common')
  const tNav = useTranslations('nav')
  const searchParams = useSearchParams()
  const clientIdFromUrl = searchParams.get('clientId') ?? ''
  const [status, setStatus] = useState('')
  const [search, setSearch] = useState('')
  const [clientIdFilter, setClientIdFilter] = useState(clientIdFromUrl)
  const { data: me } = useAuthMe()
  const { data: projects, isLoading } = useProjects(status || undefined)

  useEffect(() => {
    setClientIdFilter(clientIdFromUrl)
  }, [clientIdFromUrl])

  const filtered = projects?.filter((p) => {
    if (clientIdFilter && p.client?.id !== clientIdFilter) return false
    if (
      !search ||
      p.title.toLowerCase().includes(search.toLowerCase()) ||
      p.client?.name?.toLowerCase().includes(search.toLowerCase())
    ) {
      return true
    }
    return false
  })

  const statuses = [
    { value: '', label: t('statusFilter.all') },
    { value: 'draft', label: t('statusFilter.draft') },
    { value: 'matched', label: t('statusFilter.matched') },
    { value: 'contract_signed', label: t('statusFilter.contract_signed') },
    { value: 'active_escrow', label: t('statusFilter.active_escrow') },
    { value: 'in_execution', label: t('statusFilter.in_execution') },
    { value: 'closing', label: t('statusFilter.closing') },
    { value: 'closed', label: t('statusFilter.closed') },
    { value: 'rejected', label: t('statusFilter.rejected') },
  ]

  const count = filtered?.length ?? 0

  return (
    <>
      <div className="p-4 sm:p-6">
        {me?.role === 'client' ? (
          <div className="mb-4 rounded-lg border border-warning/35 bg-warning/10 px-4 py-3 text-sm text-warning">
            {t.rich('bannerClient', {
              strong: (chunks) => <strong>{chunks}</strong>,
              code: (chunks) => <code className="text-xs">{chunks}</code>,
            })}
          </div>
        ) : null}
        {me?.role === 'worker' ? (
          <div className="mb-4 rounded-lg border border-warning/35 bg-warning/10 px-4 py-3 text-sm text-warning">
            {t.rich('bannerWorker', {
              strong: (chunks) => <strong>{chunks}</strong>,
            })}
          </div>
        ) : null}
        <PageHeader
          title={t('title')}
          subtitle={t('subtitleCount', { count })}
          actions={
            <div className="flex w-full flex-col gap-2 sm:w-auto sm:flex-row">
              <Button asChild variant="primary" size="sm" className="w-full sm:w-auto">
                <Link href="/projects/new" className="inline-flex items-center justify-center gap-2 whitespace-nowrap">
                  <PlusCircle className="h-4 w-4" /> {tNav('newProject')}
                </Link>
              </Button>
              <Button variant="secondary" size="sm" className="w-full sm:w-auto">
                <Download className="h-4 w-4" /> {t('exportCsv')}
              </Button>
            </div>
          }
        />

        {clientIdFilter ? (
          <div className="mb-4 flex items-center justify-between gap-3 rounded-lg border border-accent/30 bg-accent/5 px-4 py-3 text-sm">
            <span className="text-text-secondary">{t('filterByClientActive')}</span>
            <button
              type="button"
              onClick={() => setClientIdFilter('')}
              className="text-accent font-medium hover:underline shrink-0"
            >
              {t('filterByClientClear')}
            </button>
          </div>
        ) : null}

        <Card className="mb-4">
          <div className="flex flex-col gap-4 sm:flex-row sm:flex-wrap sm:items-end">
            <div className="min-w-0 flex-1 sm:min-w-48">
              <Input
                label={tCommon('search')}
                placeholder={t('searchPlaceholder')}
                value={search}
                onChange={(e) => setSearch(e.target.value)}
              />
            </div>
            <div className="flex w-full flex-col gap-1.5 sm:w-auto">
              <label className="text-sm font-medium text-text-primary">{tCommon('status')}</label>
              <select
                value={status}
                onChange={(e) => setStatus(e.target.value)}
                className="w-full rounded-input border border-border bg-surface px-4 py-2.5 text-text-primary focus:border-accent focus:outline-none sm:w-auto"
              >
                {statuses.map((s) => (
                  <option key={s.value} value={s.value}>{s.label}</option>
                ))}
              </select>
            </div>
          </div>
        </Card>

        <Card padding={false}>
          <ProjectsTable projects={filtered} isLoading={isLoading} />
        </Card>
      </div>
    </>
  )
}

export default function ProjectsPage() {
  return (
    <Suspense>
      <ProjectsPageInner />
    </Suspense>
  )
}
