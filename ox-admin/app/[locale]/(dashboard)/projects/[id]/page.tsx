'use client'

import { useMemo, useState } from 'react'
import { useParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  ProjectStatusSelect,
  hasStatusTransitions,
} from '@/components/features/projects/ProjectStatusSelect'
import { PhaseTimeline } from '@/components/features/projects/PhaseTimeline'
import { ProjectTimeline } from '@/components/features/projects/ProjectTimeline'
import { ProjectReports } from '@/components/features/projects/ProjectReports'
import { ProjectPublicLink } from '@/components/features/projects/ProjectPublicLink'
import { ClientShareSection } from '@/components/features/projects/ClientShareSection'
import { InvitePanel } from '@/components/features/projects/InvitePanel'
import { AssignmentsPanel } from '@/components/features/assignments/AssignmentsPanel'
import { EvidenceLocationLabel } from '@/components/features/maps/EvidenceLocationLabel'
import { useProjectAssignments } from '@/lib/queries/useAssignments'
import { useProject, useProjectEvidences } from '@/lib/queries/useProjects'
import { useInvoices } from '@/lib/queries/useInvoices'
import { matchingOperations } from '@/lib/utils/matchingEligibility'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import { ArrowLeft, MapPin, Calendar, DollarSign, Users } from 'lucide-react'

type ProjectTab = 'details' | 'team' | 'phases' | 'payments' | 'documents'

export default function ProjectDetailPage() {
  const { id } = useParams<{ id: string }>()
  const t = useTranslations('projectDetail')
  const tBadge = useTranslations('badge')
  const tCommon = useTranslations('common')
  const { data: project, isLoading } = useProject(id)
  const { data: directEvidences = [], isLoading: evidencesLoading } = useProjectEvidences(id)
  const { data: assignments = [] } = useProjectAssignments(id)
  const { data: allInvoices = [], isLoading: invoicesLoading } = useInvoices()
  const [tab, setTab] = useState<ProjectTab>('details')

  const projectInvoices = useMemo(
    () => allInvoices.filter((inv) => inv.projectId === id),
    [allInvoices, id],
  )

  if (isLoading) {
    return (
      <>
        <Header title={t('loadingTitle')} />
        <div className="p-6 space-y-4">
          <Skeleton className="h-8 w-48" />
          <Skeleton className="h-48 w-full" />
          <Skeleton className="h-64 w-full" />
        </div>
      </>
    )
  }

  if (!project) return null

  const contract = project.contract
  const { canOperate: showMatchingAction, isSwap } = matchingOperations({
    projectStatus: project.status,
    assignments,
    contractWorkerId: contract?.workerId,
    contract,
    phases: project.phases,
  })
  const hasAnyAction = hasStatusTransitions(project.status) || showMatchingAction
  const hasPhases = (project.phases ?? []).length > 0
  const canManualAdvance = !hasPhases && (project.status === 'in_execution' || project.status === 'closing')

  const tabs: { id: ProjectTab; label: string }[] = [
    { id: 'details', label: t('tabs.details') },
    { id: 'team', label: t('tabs.team') },
    { id: 'phases', label: t('tabs.phases') },
    { id: 'payments', label: t('tabs.payments') },
    { id: 'documents', label: t('tabs.documents') },
  ]

  return (
    <>
      <Header title={project.title} />
      <div className="p-6 space-y-6 max-w-4xl mx-auto">
        <Link href="/projects" className="inline-flex items-center gap-2 text-text-secondary hover:text-text-primary text-sm">
          <ArrowLeft className="w-4 h-4" /> {t('back')}
        </Link>

        <ClientShareSection
          projectId={project.id}
          publicUrl={project.publicUrl}
          projectTitle={project.title}
          clientName={project.client?.name}
          organizationName={project.organization?.name ?? null}
          publicPortalIdentifiedAt={project.publicPortalIdentifiedAt ?? null}
        />

        <div className="flex flex-wrap gap-1 border-b border-border pb-px">
          {tabs.map(({ id: tid, label }) => (
            <button
              key={tid}
              type="button"
              onClick={() => setTab(tid)}
              className={`rounded-t-lg px-3 py-2 text-sm font-medium transition-colors ${
                tab === tid
                  ? 'bg-surface border border-border border-b-0 text-text-primary -mb-px mb-[-1px]'
                  : 'text-text-secondary hover:text-text-primary'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        {tab === 'details' && (
          <>
            <Card>
              <div className="flex items-start justify-between flex-wrap gap-4 mb-4">
                <div>
                  <h2 className="text-xl font-bold text-text-primary mb-1">{project.title}</h2>
                  <div className="flex items-center gap-4 text-sm text-text-secondary flex-wrap">
                    {project.location && (
                      <span className="flex items-center gap-1">
                        <MapPin className="w-4 h-4" /> {project.location}
                      </span>
                    )}
                    {project.deadline && (
                      <span className="flex items-center gap-1">
                        <Calendar className="w-4 h-4" /> {formatDate(project.deadline)}
                      </span>
                    )}
                    <span className="flex items-center gap-1">
                      <DollarSign className="w-4 h-4" /> {formatCurrency(Number(project.budget))}
                    </span>
                  </div>
                </div>
                <Badge status={project.status} />
              </div>

              <div className="pt-4 border-t border-border">
                <p className="text-xs text-text-secondary mb-1">{tCommon('client')}</p>
                <p className="text-text-primary font-medium">{project.client?.name}</p>
                <p className="text-text-secondary text-sm">{project.client?.email}</p>
              </div>

              {contract && (
                <div className="pt-4 mt-4 border-t border-border">
                  <p className="text-xs text-text-secondary mb-1">{t('assignedWorker')}</p>
                  <p className="text-text-primary font-medium">
                    {contract.worker?.user?.name ?? '—'}
                  </p>
                  <p className="text-xs text-text-disabled mt-1">
                    {contract.signedAt
                      ? t('contractSigned')
                      : contract.escrow
                        ? t('escrowActive')
                        : t('awaitingSignature')}
                  </p>
                </div>
              )}

              <div className="pt-4 mt-4 border-t border-border">
                <p className="text-sm font-medium text-text-secondary mb-3">
                  {t('availableActions')}
                </p>
                {hasAnyAction ? (
                  <div className="flex flex-wrap items-center gap-2">
                    <ProjectStatusSelect
                      projectId={project.id}
                      currentStatus={project.status}
                      allowManualAdvance={canManualAdvance}
                    />
                    {showMatchingAction && (
                      <Link href={`/matching/${project.id}`}>
                        <Button variant="primary" size="sm">
                          <Users className="w-4 h-4" />
                          {isSwap ? t('swapWorker') : t('viewCandidates')}
                        </Button>
                      </Link>
                    )}
                    <div className="ml-auto">
                      <InvitePanel projectId={project.id} clientPhone={null} compact />
                    </div>
                  </div>
                ) : (
                  <p className="text-sm text-text-disabled">{t('noActions')}</p>
                )}
              </div>
            </Card>
          </>
        )}

        {tab === 'team' && (
          <div className="space-y-4">
            {showMatchingAction && (
              <Card>
                <p className="text-sm text-text-secondary mb-3">{t('teamMatchingIntro')}</p>
                <Link href={`/matching/${project.id}`}>
                  <Button variant="primary" size="md">
                    <Users className="w-4 h-4" />
                    {isSwap ? t('swapWorker') : t('viewCandidates')}
                  </Button>
                </Link>
              </Card>
            )}
            <AssignmentsPanel projectId={project.id} projectStatus={project.status} />
          </div>
        )}

        {tab === 'phases' && (
          <div className="space-y-6">
            <Card>
              <h3 className="text-text-primary font-semibold mb-4">{t('phasesTitle')}</h3>
              <PhaseTimeline projectId={project.id} phases={project.phases ?? []} />
            </Card>
            <Card>
              <h3 className="text-text-primary font-semibold mb-4">{t('generalEvidenceTitle')}</h3>
              {evidencesLoading ? (
                <Skeleton className="h-24 w-full" />
              ) : directEvidences.length === 0 ? (
                <p className="text-sm text-text-secondary">{t('generalEvidenceEmpty')}</p>
              ) : (
                <div className="grid grid-cols-2 md:grid-cols-3 gap-3">
                  {directEvidences.map((evidence) => (
                    <div
                      key={evidence.id}
                      className="group rounded-xl border border-border overflow-hidden bg-surface hover:bg-surface-hover transition-colors"
                    >
                      <a href={evidence.url} target="_blank" rel="noreferrer" className="block">
                        {String(evidence.type ?? '').startsWith('video/') ? (
                          <video
                            src={evidence.url}
                            className="w-full h-32 object-cover bg-black"
                            muted
                            playsInline
                            preload="metadata"
                          />
                        ) : (
                          <img
                            src={evidence.url}
                            alt={t('generalEvidenceItemAlt')}
                            className="w-full h-32 object-cover"
                            loading="lazy"
                          />
                        )}
                      </a>
                      <div className="px-3 py-2 text-xs text-text-secondary space-y-1">
                        <div className="flex items-center justify-between gap-2">
                          <span className="truncate">
                            {evidence.uploader?.name ?? t('generalEvidenceUnknownUploader')}
                          </span>
                          <span>{new Date(evidence.uploadedAt).toLocaleDateString()}</span>
                        </div>
                        {evidence.latitude != null && evidence.longitude != null && (
                          <EvidenceLocationLabel
                            latitude={evidence.latitude}
                            longitude={evidence.longitude}
                            compact
                          />
                        )}
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </Card>
            <ProjectTimeline projectId={project.id} />
          </div>
        )}

        {tab === 'payments' && (
          <Card padding={false}>
            <div className="px-6 py-4 border-b border-border flex flex-wrap items-center justify-between gap-3">
              <h3 className="text-text-primary font-semibold">{t('paymentsTitle')}</h3>
              <Link href={`/invoices/new?project=${encodeURIComponent(project.id)}`}>
                <Button variant="secondary" size="sm">{t('paymentsNew')}</Button>
              </Link>
            </div>
            <div className="p-6">
              {invoicesLoading ? (
                <Skeleton className="h-24 w-full" />
              ) : projectInvoices.length === 0 ? (
                <p className="text-sm text-text-secondary">{t('paymentsEmpty')}</p>
              ) : (
                <ul className="divide-y divide-border rounded-lg border border-border overflow-hidden">
                  {projectInvoices.map((inv) => (
                    <li key={inv.id} className="flex flex-wrap items-center justify-between gap-2 px-4 py-3 bg-surface hover:bg-surface-hover/80">
                      <div>
                        <p className="font-medium text-text-primary">{inv.number}</p>
                        <p className="text-xs text-text-secondary">
                          {formatCurrency(inv.totalAmount)} · {tBadge(inv.status)}
                        </p>
                      </div>
                      <Link href={`/invoices/${inv.id}`}>
                        <Button variant="ghost" size="sm">{t('paymentsView')}</Button>
                      </Link>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </Card>
        )}

        {tab === 'documents' && (
          <div className="space-y-6">
            <p className="text-sm text-text-secondary">{t('documentsHint')}</p>
            <ProjectReports projectId={project.id} />
            <ProjectPublicLink projectId={project.id} />
          </div>
        )}
      </div>
    </>
  )
}
