'use client'

import { useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { useParams } from 'next/navigation'
import { useTranslations } from 'next-intl'
import { Link, useRouter } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  ProjectStatusSelect,
  hasStatusTransitions,
} from '@/components/features/projects/ProjectStatusSelect'
import { AddPhaseModal } from '@/components/features/projects/AddPhaseModal'
import { PhaseTimePanel } from '@/components/features/projects/PhaseTimePanel'
import { ProjectTimeline } from '@/components/features/projects/ProjectTimeline'
import { ProjectReports } from '@/components/features/projects/ProjectReports'
import { ProjectPublicLink } from '@/components/features/projects/ProjectPublicLink'
import { ClientShareSection } from '@/components/features/projects/ClientShareSection'
import { InvitePanel } from '@/components/features/projects/InvitePanel'
import { AssignmentsPanel } from '@/components/features/assignments/AssignmentsPanel'
import { EvidenceLocationLabel } from '@/components/features/maps/EvidenceLocationLabel'
import { EditLocationModal } from '@/components/features/projects/EditLocationModal'
import { DeleteProjectModal } from '@/components/features/projects/DeleteProjectModal'
import { useProjectAssignments } from '@/lib/queries/useAssignments'
import { useProject, useProjectEvidences, useUpdateProject, useProjects } from '@/lib/queries/useProjects'
import { useAuthMe } from '@/lib/queries/useAuthMe'
import { useInvoices } from '@/lib/queries/useInvoices'
import { matchingOperations } from '@/lib/utils/matchingEligibility'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { formatDate } from '@/lib/utils/formatDate'
import { ArrowLeft, MapPin, Calendar, DollarSign, Users, Plus, AlertTriangle, Pencil, Check, X, Trash2, ChevronDown, Images, Play, ChevronLeft as ChevronLeftIcon, ChevronRight as ChevronRightIcon } from 'lucide-react'

type ProjectTab = 'details' | 'team' | 'phases' | 'payments' | 'documents' | 'gallery'

function ProjectSwitcher({ currentId, currentTitle }: { currentId: string; currentTitle: string }) {
  const router = useRouter()
  const { data: projects = [] } = useProjects()
  const [open, setOpen] = useState(false)
  const [search, setSearch] = useState('')
  const containerRef = useRef<HTMLDivElement>(null)
  const inputRef = useRef<HTMLInputElement>(null)

  const filtered = useMemo(() => {
    const q = search.toLowerCase()
    return projects
      .filter((p) => p.id !== currentId && (!q || p.title.toLowerCase().includes(q)))
      .slice(0, 20)
  }, [projects, currentId, search])

  function openDropdown() {
    setOpen(true)
    setSearch('')
    setTimeout(() => inputRef.current?.focus(), 0)
  }

  function navigate(id: string) {
    setOpen(false)
    router.push(`/projects/${id}`)
  }

  useEffect(() => {
    if (!open) return
    const handler = (e: MouseEvent) => {
      if (containerRef.current && !containerRef.current.contains(e.target as Node)) {
        setOpen(false)
      }
    }
    document.addEventListener('mousedown', handler)
    return () => document.removeEventListener('mousedown', handler)
  }, [open])

  return (
    <div ref={containerRef} className="relative min-w-0">
      <button
        type="button"
        onClick={open ? () => setOpen(false) : openDropdown}
        className="group flex max-w-[200px] items-center gap-1.5 rounded-md px-1 py-0.5 text-left transition-colors hover:bg-surface-hover sm:max-w-[280px]"
        title="Trocar de obra"
      >
        <span className="truncate text-base font-semibold text-text-primary sm:text-lg">
          {currentTitle}
        </span>
        <ChevronDown
          className={`h-4 w-4 shrink-0 text-text-disabled transition-transform group-hover:text-text-secondary ${open ? 'rotate-180' : ''}`}
        />
      </button>

      {open && (
        <div className="absolute left-0 top-full z-50 mt-1 w-72 rounded-lg border border-border bg-surface shadow-lg">
          <div className="border-b border-border px-3 py-2">
            <input
              ref={inputRef}
              type="search"
              placeholder="Buscar obra…"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              className="w-full rounded-md bg-surface-hover px-2 py-1.5 text-xs text-text-primary placeholder-text-disabled focus:outline-none focus:ring-1 focus:ring-accent"
            />
          </div>
          <ul className="max-h-56 overflow-y-auto py-1">
            {filtered.length === 0 ? (
              <li className="px-3 py-2 text-xs text-text-disabled">Nenhuma obra encontrada</li>
            ) : (
              filtered.map((p) => (
                <li key={p.id}>
                  <button
                    type="button"
                    onClick={() => navigate(p.id)}
                    className="flex w-full items-center gap-2 px-3 py-2 text-left text-sm hover:bg-surface-hover"
                  >
                    <span className="truncate font-medium text-text-primary">{p.title}</span>
                    <span className="ml-auto shrink-0 text-xs text-text-disabled">{p.client.name}</span>
                  </button>
                </li>
              ))
            )}
          </ul>
        </div>
      )}
    </div>
  )
}

// ─── Gallery ──────────────────────────────────────────────────────────────────

interface GalleryItem {
  id: string
  url: string
  type: string
  uploadedAt: string
  phaseName?: string
  phaseOrder?: number
}

function ProjectGallery({
  phases,
  directEvidences,
  isLoading,
}: {
  phases: Array<{ id: string; name: string; order: number; evidences?: Array<{ id: string; url: string; type: string; uploadedAt: string }> }>
  directEvidences: Array<{ id: string; url: string; type: string; uploadedAt: string }>
  isLoading: boolean
}) {
  const [lightbox, setLightbox] = useState<{ items: GalleryItem[]; index: number } | null>(null)

  const allItems = useMemo<GalleryItem[]>(() => {
    const phaseItems: GalleryItem[] = phases.flatMap((phase) =>
      (phase.evidences ?? []).map((e) => ({
        ...e,
        phaseName: phase.name,
        phaseOrder: phase.order,
      })),
    )
    const directItems: GalleryItem[] = directEvidences.map((e) => ({ ...e }))
    return [...phaseItems, ...directItems].sort(
      (a, b) => new Date(b.uploadedAt).getTime() - new Date(a.uploadedAt).getTime(),
    )
  }, [phases, directEvidences])

  const byPhase = useMemo(() => {
    const grouped = new Map<string, GalleryItem[]>()
    for (const item of allItems) {
      const key = item.phaseName ?? '__direct__'
      const arr = grouped.get(key) ?? []
      arr.push(item)
      grouped.set(key, arr)
    }
    return grouped
  }, [allItems])

  if (isLoading) {
    return (
      <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
        {Array.from({ length: 8 }).map((_, i) => (
          <div key={i} className="h-32 animate-pulse rounded-xl bg-surface-hover" />
        ))}
      </div>
    )
  }

  if (allItems.length === 0) {
    return (
      <Card>
        <div className="flex flex-col items-center gap-3 py-16 text-center">
          <Images className="h-10 w-10 text-text-disabled" />
          <p className="text-sm text-text-secondary">Nenhuma mídia disponível ainda</p>
          <p className="text-xs text-text-disabled">As fotos e vídeos enviados nas fases aparecerão aqui</p>
        </div>
      </Card>
    )
  }

  return (
    <>
      <div className="space-y-6">
        {Array.from(byPhase.entries()).map(([phaseKey, items]) => (
          <Card key={phaseKey} padding={false}>
            <div className="border-b border-border px-4 py-3">
              <h3 className="text-sm font-semibold text-text-primary">
                {phaseKey === '__direct__' ? 'Sem fase (uploads diretos)' : phaseKey}
              </h3>
              <p className="text-xs text-text-secondary">{items.length} arquivo{items.length !== 1 ? 's' : ''}</p>
            </div>
            <div className="grid grid-cols-2 gap-2 p-3 md:grid-cols-4 lg:grid-cols-6">
              {items.map((item, idx) => {
                const isVideo = String(item.type ?? '').startsWith('video/')
                const globalIdx = allItems.findIndex((a) => a.id === item.id)
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => setLightbox({ items: allItems, index: globalIdx })}
                    className="group relative aspect-square overflow-hidden rounded-lg border border-border bg-surface-hover transition-all hover:ring-2 hover:ring-accent hover:ring-offset-1"
                  >
                    {isVideo ? (
                      <>
                        <video
                          src={item.url}
                          className="h-full w-full object-cover"
                          muted
                          playsInline
                          preload="metadata"
                        />
                        <div className="absolute inset-0 flex items-center justify-center bg-black/30 opacity-0 transition-opacity group-hover:opacity-100">
                          <Play className="h-6 w-6 text-white" />
                        </div>
                      </>
                    ) : (
                      <img
                        src={item.url}
                        alt=""
                        className="h-full w-full object-cover"
                        loading="lazy"
                      />
                    )}
                    <div className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-black/60 to-transparent p-1.5 opacity-0 transition-opacity group-hover:opacity-100">
                      <p className="truncate text-[10px] text-white">
                        {new Date(item.uploadedAt).toLocaleDateString()}
                      </p>
                    </div>
                  </button>
                )
              })}
            </div>
          </Card>
        ))}
      </div>

      {/* Lightbox */}
      {lightbox && (
        <div
          className="fixed inset-0 z-[200] flex items-center justify-center bg-black/90 backdrop-blur-sm"
          onClick={() => setLightbox(null)}
        >
          <button
            type="button"
            onClick={(e) => { e.stopPropagation(); setLightbox(null) }}
            className="absolute right-4 top-4 rounded-full bg-white/10 p-2 text-white transition-colors hover:bg-white/20"
          >
            <X className="h-5 w-5" />
          </button>

          {lightbox.index > 0 && (
            <button
              type="button"
              onClick={(e) => { e.stopPropagation(); setLightbox((lb) => lb ? { ...lb, index: lb.index - 1 } : lb) }}
              className="absolute left-4 top-1/2 -translate-y-1/2 rounded-full bg-white/10 p-2 text-white transition-colors hover:bg-white/20"
            >
              <ChevronLeftIcon className="h-6 w-6" />
            </button>
          )}

          {lightbox.index < lightbox.items.length - 1 && (
            <button
              type="button"
              onClick={(e) => { e.stopPropagation(); setLightbox((lb) => lb ? { ...lb, index: lb.index + 1 } : lb) }}
              className="absolute right-4 top-1/2 -translate-y-1/2 rounded-full bg-white/10 p-2 text-white transition-colors hover:bg-white/20"
            >
              <ChevronRightIcon className="h-6 w-6" />
            </button>
          )}

          <div
            className="flex h-full w-full max-w-5xl flex-col items-center justify-center gap-3 p-12"
            onClick={(e) => e.stopPropagation()}
          >
            {(() => {
              const item = lightbox.items[lightbox.index]
              const isVideo = String(item?.type ?? '').startsWith('video/')
              return isVideo ? (
                <video
                  key={item.id}
                  src={item.url}
                  controls
                  autoPlay
                  className="max-h-full max-w-full rounded-lg shadow-2xl"
                />
              ) : (
                <img
                  key={item.id}
                  src={item?.url}
                  alt=""
                  className="max-h-full max-w-full rounded-lg object-contain shadow-2xl"
                />
              )
            })()}
            <div className="text-center">
              {lightbox.items[lightbox.index]?.phaseName && (
                <p className="text-sm font-medium text-white">{lightbox.items[lightbox.index].phaseName}</p>
              )}
              <p className="text-xs text-white/60">
                {lightbox.index + 1} / {lightbox.items.length}
                {' · '}
                {new Date(lightbox.items[lightbox.index]?.uploadedAt ?? '').toLocaleDateString()}
              </p>
            </div>
          </div>
        </div>
      )}
    </>
  )
}

// ─────────────────────────────────────────────────────────────────────────────

function UnderlineTab({
  active,
  onClick,
  children,
  className = 'px-2.5 py-2 text-sm sm:px-3',
}: {
  active: boolean
  onClick: () => void
  children: ReactNode
  className?: string
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-current={active ? 'page' : undefined}
      className={`relative shrink-0 transition-colors ${className} ${
        active
          ? 'font-semibold text-text-primary'
          : 'font-medium text-text-secondary hover:text-text-primary'
      }`}
    >
      {children}
      <span
        aria-hidden
        className={`absolute inset-x-2 bottom-0 h-0.5 rounded-full transition-opacity ${
          active ? 'bg-accent opacity-100' : 'opacity-0'
        }`}
      />
    </button>
  )
}

function ProjectTabBar({
  tabs,
  active,
  onChange,
}: {
  tabs: { id: ProjectTab; label: string }[]
  active: ProjectTab
  onChange: (id: ProjectTab) => void
}) {
  return (
    <nav
      className="flex min-w-0 flex-1 items-center gap-0.5 overflow-x-auto"
      aria-label="Project sections"
    >
      {tabs.map(({ id, label }) => (
        <UnderlineTab
          key={id}
          active={active === id}
          onClick={() => onChange(id)}
        >
          {label}
        </UnderlineTab>
      ))}
    </nav>
  )
}


export default function ProjectDetailPage() {
  const { id } = useParams<{ id: string }>()
  const router = useRouter()
  const t = useTranslations('projectDetail')
  const tBadge = useTranslations('badge')
  const tCommon = useTranslations('common')
  const { data: project, isLoading } = useProject(id)
  const { data: directEvidences = [], isLoading: evidencesLoading } = useProjectEvidences(id)
  const { data: assignments = [] } = useProjectAssignments(id)
  const { data: allInvoices = [], isLoading: invoicesLoading } = useInvoices()
  const [tab, setTab] = useState<ProjectTab>('phases')
  const [selectedPhaseId, setSelectedPhaseId] = useState<string>('')
  const [addPhaseOpen, setAddPhaseOpen] = useState(false)
  const [editLocationOpen, setEditLocationOpen] = useState(false)
  const [editingTitle, setEditingTitle] = useState(false)
  const [titleDraft, setTitleDraft] = useState('')
  const [titleError, setTitleError] = useState(false)
  const [deleteOpen, setDeleteOpen] = useState(false)
  const { data: me } = useAuthMe()
  const updateProject = useUpdateProject(id)

  const projectInvoices = useMemo(
    () => allInvoices.filter((inv) => inv.projectId === id),
    [allInvoices, id],
  )

  const sortedPhasesForTimePanels = useMemo(
    () => [...(project?.phases ?? [])].sort((a, b) => a.order - b.order),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [project?.phases],
  )
  const effectiveTimePhaseid = selectedPhaseId || sortedPhasesForTimePanels[0]?.id
  const selectedTimePhase = sortedPhasesForTimePanels.find((p) => p.id === effectiveTimePhaseid)

  const tabs: { id: ProjectTab; label: string }[] = [
    { id: 'phases', label: t('tabs.phases') },
    { id: 'team', label: t('tabs.team') },
    { id: 'gallery', label: 'Galeria' },
    { id: 'payments', label: t('tabs.payments') },
    { id: 'documents', label: t('tabs.documents') },
    { id: 'details', label: t('tabs.details') },
  ]

  const backLink = (
    <Link
      href="/projects"
      aria-label={t('back')}
      title={t('back')}
      className="inline-flex shrink-0 items-center justify-center text-text-secondary transition-colors hover:text-text-primary"
    >
      <ArrowLeft className="h-4 w-4" />
    </Link>
  )

  if (isLoading) {
    return (
      <>
        <Header
          leading={
            <div className="flex items-center gap-2 min-w-0">
              {backLink}
              <Skeleton className="h-6 w-40" />
            </div>
          }
          trailing={
            <ProjectTabBar tabs={tabs} active={tab} onChange={setTab} />
          }
        />
        <div className="p-6 space-y-4">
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

  return (
    <>
      <Header
        leading={
          <div className="flex items-center gap-2 min-w-0">
            {backLink}
            <ProjectSwitcher currentId={project.id} currentTitle={project.title} />
          </div>
        }
        trailing={
          <ProjectTabBar tabs={tabs} active={tab} onChange={setTab} />
        }
      />
      <div className="px-3 py-6 space-y-6">
        {tab === 'details' && (
          <>
            {project.latitude == null && (
              <button
                type="button"
                onClick={() => setEditLocationOpen(true)}
                className="w-full flex items-center gap-3 rounded-lg border border-warning/40 bg-warning-muted px-4 py-3 text-left text-sm text-warning hover:border-warning/70 transition-colors"
              >
                <AlertTriangle className="w-4 h-4 shrink-0" />
                <span className="flex-1">{t('noCoordinatesWarning')}</span>
                <span className="text-xs font-medium underline underline-offset-2">{t('editLocation')}</span>
              </button>
            )}

            <Card>
              <div className="flex items-start justify-between flex-wrap gap-4 mb-4">
                <div className="flex-1 min-w-0">
                  {editingTitle ? (
                    <form
                      className="flex items-center gap-2 mb-1"
                      onSubmit={async (e) => {
                        e.preventDefault()
                        const trimmed = titleDraft.trim()
                        if (!trimmed) return
                        setTitleError(false)
                        try {
                          await updateProject.mutateAsync({ title: trimmed })
                          setEditingTitle(false)
                        } catch {
                          setTitleError(true)
                        }
                      }}
                    >
                      <input
                        autoFocus
                        className="flex-1 min-w-0 text-xl font-bold bg-surface border border-accent rounded px-2 py-0.5 text-text-primary focus:outline-none focus:ring-2 focus:ring-accent/40"
                        value={titleDraft}
                        onChange={(e) => setTitleDraft(e.target.value)}
                        onKeyDown={(e) => { if (e.key === 'Escape') setEditingTitle(false) }}
                        maxLength={120}
                      />
                      <button
                        type="submit"
                        disabled={updateProject.isPending}
                        className="shrink-0 flex items-center justify-center w-7 h-7 rounded-full bg-accent text-white hover:bg-accent/80 disabled:opacity-50 transition-colors"
                        title={t('saveProjectTitle')}
                      >
                        <Check className="w-4 h-4" />
                      </button>
                      <button
                        type="button"
                        onClick={() => setEditingTitle(false)}
                        className="shrink-0 flex items-center justify-center w-7 h-7 rounded-full border border-border text-text-secondary hover:text-text-primary transition-colors"
                        title={tCommon('cancel')}
                      >
                        <X className="w-4 h-4" />
                      </button>
                    </form>
                  ) : (
                    <button
                      type="button"
                      onClick={() => { setTitleDraft(project.title); setTitleError(false); setEditingTitle(true) }}
                      className="group flex items-center gap-2 mb-1 text-left"
                      title={t('editProjectTitle')}
                    >
                      <h2 className="text-xl font-bold text-text-primary">{project.title}</h2>
                      <Pencil className="w-3.5 h-3.5 text-text-disabled group-hover:text-accent transition-colors shrink-0" />
                    </button>
                  )}
                  {titleError && (
                    <p className="text-xs text-error mb-1">{t('titleSaveError')}</p>
                  )}
                  <div className="flex items-center gap-4 text-sm text-text-secondary flex-wrap">
                    {project.location && (
                      <span className="flex items-center gap-1">
                        <MapPin className="w-4 h-4" /> {project.location}
                        <button
                          type="button"
                          onClick={() => setEditLocationOpen(true)}
                          className="ml-1 text-text-disabled hover:text-accent transition-colors"
                          title={t('editLocation')}
                        >
                          <Pencil className="w-3 h-3" />
                        </button>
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

              {me?.role === 'admin' && (
                <div className="pt-4 mt-4 border-t border-border">
                  <button
                    type="button"
                    onClick={() => setDeleteOpen(true)}
                    className="inline-flex items-center gap-2 rounded-btn border border-error/30 px-3 py-2 text-sm font-medium text-error transition-colors hover:bg-error-muted"
                  >
                    <Trash2 className="w-4 h-4" />
                    {t('deleteProject')}
                  </button>
                </div>
              )}
            </Card>
            <ClientShareSection
              projectId={project.id}
              publicUrl={project.publicUrl}
              projectTitle={project.title}
              clientName={project.client?.name}
              organizationName={project.organization?.name ?? null}
              publicPortalIdentifiedAt={project.publicPortalIdentifiedAt ?? null}
            />
            <EditLocationModal
              isOpen={editLocationOpen}
              onClose={() => setEditLocationOpen(false)}
              project={project}
            />
          </>
        )}

        {tab === 'team' && (
          <AssignmentsPanel projectId={project.id} projectStatus={project.status} />
        )}

        {tab === 'gallery' && (
          <ProjectGallery
            phases={project.phases ?? []}
            directEvidences={directEvidences}
            isLoading={evidencesLoading}
          />
        )}

        {tab === 'phases' && (
          <div className="space-y-6">
            {sortedPhasesForTimePanels.length === 0 && (
              <button
                type="button"
                onClick={() => setAddPhaseOpen(true)}
                className="w-full flex flex-col items-center justify-center gap-3 rounded-xl border-2 border-dashed border-border hover:border-accent text-text-disabled hover:text-accent transition-colors py-14"
              >
                <div className="w-12 h-12 rounded-full border-2 border-current flex items-center justify-center">
                  <Plus className="w-6 h-6" />
                </div>
                <span className="text-sm font-medium">{t('addPhase')}</span>
              </button>
            )}
            {sortedPhasesForTimePanels.length > 0 && (
              <Card>
                <div className="flex items-center gap-0.5 overflow-x-auto pb-3 mb-4 border-b border-border">
                  {sortedPhasesForTimePanels.map((phase, i) => (
                    <UnderlineTab
                      key={phase.id}
                      active={phase.id === effectiveTimePhaseid}
                      onClick={() => setSelectedPhaseId(phase.id)}
                      className="flex items-center gap-2 px-3 py-2 text-sm"
                    >
                      <span
                        className={`w-5 h-5 rounded-full border flex items-center justify-center text-[10px] font-semibold shrink-0 ${
                          phase.id === effectiveTimePhaseid
                            ? 'border-accent/40 bg-accent/10 text-accent'
                            : 'border-border bg-surface-hover text-text-secondary'
                        }`}
                      >
                        {i + 1}
                      </span>
                      <span className="max-w-[140px] truncate">{phase.name}</span>
                    </UnderlineTab>
                  ))}
                  <button
                    type="button"
                    onClick={() => setAddPhaseOpen(true)}
                    className="ml-1 shrink-0 flex items-center justify-center w-7 h-7 rounded-full text-accent hover:bg-accent/10 transition-colors"
                    aria-label="Nova fase"
                  >
                    <Plus className="w-4 h-4" />
                  </button>
                </div>
                {selectedTimePhase && (
                  <PhaseTimePanel
                    key={selectedTimePhase.id}
                    phaseId={selectedTimePhase.id}
                    phaseName={selectedTimePhase.name}
                    projectId={project.id}
                    assignedWorkerId={selectedTimePhase.assignedWorkerId}
                    assignedWorker={selectedTimePhase.assignedWorker}
                  />
                )}
              </Card>
            )}
            <AddPhaseModal
              projectId={project.id}
              isOpen={addPhaseOpen}
              onClose={() => setAddPhaseOpen(false)}
            />
            <ProjectTimeline projectId={project.id} />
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
