'use client'

import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { PageHeader } from '@/components/layout/PageHeader'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Skeleton } from '@/components/ui/Skeleton'
import { useProjects } from '@/lib/queries/useProjects'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { MapPin, ArrowRight, Users, Clock, CheckCircle } from 'lucide-react'

const MATCHABLE_STATUSES = ['submitted', 'matched', 'contract_signed']

export default function MatchingIndexPage() {
  const t = useTranslations('matching')
  const { data: projects, isLoading } = useProjects()

  const matchable = projects?.filter((p) => MATCHABLE_STATUSES.includes(p.status)) ?? []

  const stats = {
    total: matchable.length,
    needsWorker: matchable.filter((p) => p.status === 'submitted').length,
    matched: matchable.filter((p) => p.status === 'matched').length,
    active: matchable.filter((p) => p.status === 'contract_signed').length,
  }

  return (
    <>
      <Header title={t('indexTitle')} />
      <div className="p-6 space-y-6">
        <PageHeader title={t('indexTitle')} subtitle={t('indexSubtitle')} />

        {/* Stats row */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          {[
            { label: t('statTotal'), value: stats.total, icon: Users, color: 'text-accent', bg: 'bg-accent/10' },
            { label: t('statNeedsWorker'), value: stats.needsWorker, icon: Clock, color: 'text-amber-500', bg: 'bg-amber-500/10' },
            { label: t('statMatched'), value: stats.matched, icon: CheckCircle, color: 'text-blue-500', bg: 'bg-blue-500/10' },
            { label: t('statActive'), value: stats.active, icon: ArrowRight, color: 'text-success', bg: 'bg-success-muted' },
          ].map(({ label, value, icon: Icon, color, bg }) => (
            <Card key={label}>
              <div className="flex items-center gap-3">
                <div className={`w-10 h-10 rounded-lg flex items-center justify-center ${bg}`}>
                  <Icon className={`w-5 h-5 ${color}`} />
                </div>
                <div>
                  <p className="text-2xl font-bold text-text-primary">{value}</p>
                  <p className="text-xs text-text-secondary">{label}</p>
                </div>
              </div>
            </Card>
          ))}
        </div>

        {/* Project list */}
        {isLoading ? (
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            {[1, 2, 3, 4, 5, 6].map((i) => (
              <Skeleton key={i} className="h-48 w-full rounded-card" />
            ))}
          </div>
        ) : matchable.length === 0 ? (
          <Card>
            <div className="py-16 text-center">
              <Users className="w-12 h-12 text-text-disabled mx-auto mb-3" />
              <p className="text-text-secondary font-medium">{t('indexEmpty')}</p>
              <p className="text-text-disabled text-sm mt-1">{t('indexEmptyHint')}</p>
            </div>
          </Card>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            {matchable.map((project) => (
              <Link
                key={project.id}
                href={`/matching/${project.id}`}
                className="block group"
              >
                <Card className="h-full hover:border-accent/40 hover:shadow-md transition-all">
                  <div className="flex items-start justify-between mb-3">
                    <Badge status={project.status} />
                    <ArrowRight className="w-4 h-4 text-text-disabled group-hover:text-accent transition-colors" />
                  </div>
                  <h3 className="text-text-primary font-semibold text-sm leading-snug mb-1 line-clamp-2">
                    {project.title}
                  </h3>
                  {project.location && (
                    <p className="text-text-secondary text-xs flex items-center gap-1 mb-3">
                      <MapPin className="w-3 h-3 shrink-0" /> {project.location}
                    </p>
                  )}
                  <div className="flex items-center justify-between mt-auto pt-3 border-t border-border">
                    <span className="text-accent font-semibold text-sm">
                      {formatCurrency(Number(project.budget))}
                    </span>
                    {project.contract?.worker?.user?.name ? (
                      <span className="text-xs text-text-secondary bg-surface-hover px-2 py-1 rounded-full">
                        {project.contract.worker.user.name}
                      </span>
                    ) : (
                      <span className="text-xs text-amber-500 bg-amber-500/10 px-2 py-1 rounded-full">
                        {t('noWorker')}
                      </span>
                    )}
                  </div>
                </Card>
              </Link>
            ))}
          </div>
        )}
      </div>
    </>
  )
}
