'use client'

import { useRef, useState } from 'react'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Play, X, PlusCircle, Pencil, Check } from 'lucide-react'
import { motion, AnimatePresence } from 'framer-motion'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { EvidenceLocationLabel } from '@/components/features/maps/EvidenceLocationLabel'
import { formatCurrency } from '@/lib/utils/formatCurrency'
import { normalizePhaseStatusForBadge } from '@/lib/utils/phaseStatus'
import type { Phase } from '@/lib/queries/useProjects'
import { useWorkersPicker } from '@/lib/queries/useAssignments'
import { usePatchProjectPhase } from '@/lib/queries/useProjects'
import { AddPhaseModal } from './AddPhaseModal'

interface PhaseTimelineProps {
  projectId: string
  phases: Phase[]
}

function isVideoEvidence(type: string | undefined) {
  return (type ?? '').toLowerCase().startsWith('video/')
}

function WorkerAvatar({
  name,
  avatarUrl,
}: {
  name: string
  avatarUrl?: string | null
}) {
  const initial = name.trim().slice(0, 1).toUpperCase() || '?'
  if (avatarUrl) {
    return (
      <img
        src={avatarUrl}
        alt=""
        className="w-7 h-7 rounded-full object-cover border border-border shrink-0"
      />
    )
  }
  return (
    <span className="w-7 h-7 rounded-full bg-surface-hover border border-border flex items-center justify-center text-[11px] font-medium text-text-secondary shrink-0">
      {initial}
    </span>
  )
}

export function PhaseTimeline({ projectId, phases }: PhaseTimelineProps) {
  const t = useTranslations('phaseTimeline')
  const sorted = [...phases].sort((a, b) => a.order - b.order)
  const [lightbox, setLightbox] = useState<{
    url: string
    type: string
    latitude?: number | null
    longitude?: number | null
  } | null>(null)
  const [addPhaseOpen, setAddPhaseOpen] = useState(false)
  const [renamingPhaseId, setRenamingPhaseId] = useState<string | null>(null)
  const [renameDraft, setRenameDraft] = useState('')
  const renameInputRef = useRef<HTMLInputElement>(null)
  const { data: allWorkers = [], isLoading: workersLoading } = useWorkersPicker()
  const patchPhase = usePatchProjectPhase(projectId)

  function startRename(phase: Phase) {
    setRenameDraft(phase.name)
    setRenamingPhaseId(phase.id)
    setTimeout(() => renameInputRef.current?.select(), 0)
  }

  async function commitRename(phaseId: string) {
    const trimmed = renameDraft.trim()
    if (!trimmed) { setRenamingPhaseId(null); return }
    setRenamingPhaseId(null)
    await patchPhase.mutateAsync({ phaseId, name: trimmed })
  }

  if (sorted.length === 0) {
    return (
      <>
        <div className="border border-dashed border-border rounded-lg p-8 text-center">
          <p className="text-text-secondary text-sm mb-1">{t('emptyTitle')}</p>
          <p className="text-text-disabled text-xs mb-4">{t('emptyHint')}</p>
          <button
            type="button"
            onClick={() => setAddPhaseOpen(true)}
            className="inline-flex items-center gap-2 text-accent text-sm hover:text-accent/80"
          >
            <PlusCircle className="w-4 h-4" /> {t('addPhase')}
          </button>
        </div>
        <AddPhaseModal
          projectId={projectId}
          isOpen={addPhaseOpen}
          onClose={() => setAddPhaseOpen(false)}
        />
      </>
    )
  }

  return (
    <>
      <div className="overflow-x-auto pb-2">
        <div className="flex items-stretch gap-3 min-w-max">
          {sorted.map((phase, i) => (
            <div key={phase.id} className="flex items-center gap-3">
              <div className="w-[260px] rounded-lg border border-border bg-surface shadow-sm p-4">
                <div className="flex items-center justify-between mb-3">
                  <div className="w-8 h-8 rounded-full bg-surface-hover border border-border flex items-center justify-center text-xs text-text-secondary font-medium">
                    {i + 1}
                  </div>
                  <Badge status={normalizePhaseStatusForBadge(phase.status)} />
                </div>
                <div className="flex items-start justify-between gap-3">
                  {renamingPhaseId === phase.id ? (
                    <form
                      className="flex flex-1 items-center gap-1 min-w-0"
                      onSubmit={(e) => { e.preventDefault(); commitRename(phase.id) }}
                    >
                      <input
                        ref={renameInputRef}
                        autoFocus
                        value={renameDraft}
                        onChange={(e) => setRenameDraft(e.target.value)}
                        onKeyDown={(e) => { if (e.key === 'Escape') setRenamingPhaseId(null) }}
                        onBlur={() => commitRename(phase.id)}
                        maxLength={200}
                        className="flex-1 min-w-0 rounded border border-accent bg-surface px-1.5 py-0.5 text-sm text-text-primary focus:outline-none focus:ring-1 focus:ring-accent/50"
                      />
                      <button type="submit" className="shrink-0 text-accent hover:text-accent/70">
                        <Check className="w-3.5 h-3.5" />
                      </button>
                    </form>
                  ) : (
                    <button
                      type="button"
                      onClick={() => startRename(phase)}
                      className="group flex min-w-0 items-center gap-1.5 text-left"
                      title="Renomear fase"
                    >
                      <span className="truncate text-sm font-medium leading-snug text-text-primary">
                        {phase.name}
                      </span>
                      <Pencil className="h-3 w-3 shrink-0 text-text-disabled opacity-0 transition-opacity group-hover:opacity-100" />
                    </button>
                  )}
                  <span className="shrink-0 whitespace-nowrap text-sm text-text-secondary">
                    {formatCurrency(Number(phase.amount))}
                  </span>
                </div>

                <div className="mt-3 space-y-1.5">
                  <p className="text-xs text-text-secondary">{t('assignee')}</p>
                  <div className="flex items-center gap-2 min-w-0">
                    {phase.assignedWorker?.user?.name ? (
                      <WorkerAvatar
                        name={phase.assignedWorker.user.name}
                        avatarUrl={phase.assignedWorker.user.avatarUrl}
                      />
                    ) : null}
                    <select
                      aria-label={t('assignee')}
                      disabled={workersLoading || patchPhase.isPending}
                      value={phase.assignedWorkerId ?? ''}
                      onChange={(e) => {
                        const v = e.target.value
                        const next = v === '' ? null : v
                        if (next === (phase.assignedWorkerId ?? null)) return
                        patchPhase.mutate({ phaseId: phase.id, assignedWorkerId: next })
                      }}
                      className="flex-1 min-w-0 rounded-md border border-border bg-surface px-2 py-1.5 text-sm text-text-primary focus:outline-none focus:ring-2 focus:ring-accent disabled:opacity-50"
                    >
                      <option value="">{t('assigneeNone')}</option>
                      {phase.assignedWorkerId &&
                        !allWorkers.some((w) => w.id === phase.assignedWorkerId) && (
                          <option value={phase.assignedWorkerId}>
                            {phase.assignedWorker?.user?.name ?? phase.assignedWorkerId}
                          </option>
                        )}
                      {allWorkers.map((w) => (
                        <option key={w.id} value={w.id}>
                          {w.user.name}
                        </option>
                      ))}
                    </select>
                  </div>
                </div>

                {phase.evidences && phase.evidences.length > 0 && (
                  <p className="mt-2 text-xs text-text-secondary">
                    {t('evidenceCount', { count: phase.evidences.length })}
                  </p>
                )}

                {phase.evidences && phase.evidences.length > 0 && (
                  <div className="mt-2 flex gap-2 flex-wrap">
                    {phase.evidences.map((ev) => (
                      <button
                        key={ev.id}
                        type="button"
                        onClick={() =>
                          setLightbox({
                            url: ev.url,
                            type: ev.type,
                            latitude: ev.latitude ?? null,
                            longitude: ev.longitude ?? null,
                          })
                        }
                        className="relative w-16 h-16 rounded overflow-hidden border border-border hover:border-accent transition-colors focus:outline-none focus:ring-2 focus:ring-accent bg-surface-hover"
                      >
                        {isVideoEvidence(ev.type) ? (
                          <>
                            <video
                              src={ev.url}
                              muted
                              playsInline
                              preload="metadata"
                              className="absolute inset-0 w-full h-full object-cover opacity-70 pointer-events-none"
                            />
                            <span className="absolute inset-0 flex items-center justify-center text-text-primary/90">
                              <Play className="w-7 h-7 drop-shadow-md" aria-hidden />
                            </span>
                          </>
                        ) : (
                          <img
                            src={ev.url}
                            alt={t('evidenceAlt')}
                            className="w-full h-full object-cover"
                          />
                        )}
                      </button>
                    ))}
                  </div>
                )}

                <div className="mt-3 flex flex-wrap gap-2 items-center">
                  {phase.evidences && phase.evidences.length > 0 && (
                    <Button
                      variant="ghost"
                      size="sm"
                      type="button"
                      onClick={() =>
                        setLightbox({
                          url: phase.evidences![0].url,
                          type: phase.evidences![0].type,
                          latitude: phase.evidences![0].latitude ?? null,
                          longitude: phase.evidences![0].longitude ?? null,
                        })
                      }
                    >
                      {t('viewGallery')}
                    </Button>
                  )}
                  <Link href={`/invoices/new?project=${encodeURIComponent(projectId)}&phase=${encodeURIComponent(phase.id)}`}>
                    <Button variant="secondary" size="sm" type="button">
                      {t('sendInvoice')}
                    </Button>
                  </Link>
                </div>
              </div>
              {i < sorted.length - 1 && <div className="h-px w-6 bg-border" />}
            </div>
          ))}
          <div className="flex items-center pl-3">
            <button
              type="button"
              onClick={() => setAddPhaseOpen(true)}
              className="flex flex-col items-center justify-center w-[120px] h-[120px] rounded-lg border border-dashed border-border hover:border-accent text-text-disabled hover:text-accent transition-colors gap-2"
            >
              <PlusCircle className="w-6 h-6" />
              <span className="text-xs">{t('addPhase')}</span>
            </button>
          </div>
        </div>
      </div>

      <AddPhaseModal
        projectId={projectId}
        isOpen={addPhaseOpen}
        onClose={() => setAddPhaseOpen(false)}
      />

      <AnimatePresence>
        {lightbox && (
          <motion.div
            className="fixed inset-0 bg-black/90 z-50 flex items-center justify-center"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={() => setLightbox(null)}
          >
            <button
              type="button"
              className="absolute top-4 right-4 text-text-primary/70 hover:text-text-primary transition-colors"
              onClick={() => setLightbox(null)}
            >
              <X className="w-7 h-7" />
            </button>
            <div
              className="flex flex-col items-center gap-3 max-w-[90vw]"
              onClick={(e) => e.stopPropagation()}
            >
              {isVideoEvidence(lightbox.type) ? (
                <video
                  src={lightbox.url}
                  controls
                  playsInline
                  className="max-w-[90vw] max-h-[85vh] rounded-lg"
                />
              ) : (
                <motion.img
                  src={lightbox.url}
                  alt={t('evidenceExpandedAlt')}
                  className="max-w-[90vw] max-h-[85vh] object-contain rounded-lg"
                  initial={{ scale: 0.9, opacity: 0 }}
                  animate={{ scale: 1, opacity: 1 }}
                  exit={{ scale: 0.9, opacity: 0 }}
                />
              )}
              {lightbox.latitude != null && lightbox.longitude != null && (
                <div className="bg-surface/95 border border-border rounded-full px-3 py-1.5 shadow-md">
                  <EvidenceLocationLabel
                    latitude={lightbox.latitude}
                    longitude={lightbox.longitude}
                    compact
                  />
                </div>
              )}
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </>
  )
}
