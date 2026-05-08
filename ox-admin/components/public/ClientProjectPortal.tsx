'use client'

import { useMemo, useState } from 'react'
import type { PublicProjectPhase, PublicProjectView } from './types'
import { portalCopy } from './labels'
import { PublicPhaseGallery } from './PublicPhaseGallery'
import { PublicCommentForm } from './PublicCommentForm'
import { PublicPendingInvoices } from './PublicPendingInvoices'
import { PublicIdentifyForm } from './PublicIdentifyForm'
import { cn } from '@/lib/utils/cn'

function phaseLabel(status: string) {
  return portalCopy.statusPhase[status] ?? status
}

function projectLabel(status: string) {
  return portalCopy.statusProject[status] ?? status
}

const PROJECT_BADGE: Record<string, string> = {
  draft: 'bg-slate-100 text-slate-600',
  matched: 'bg-blue-50 text-blue-700',
  contract_signed: 'bg-blue-50 text-blue-700',
  active_escrow: 'bg-sky-50 text-sky-800',
  in_execution: 'bg-emerald-50 text-emerald-800',
  closing: 'bg-amber-50 text-amber-900',
  closed: 'bg-slate-100 text-slate-600',
  rejected: 'bg-red-50 text-red-800',
}

const PHASE_BADGE: Record<string, string> = {
  pending: 'bg-slate-100 text-slate-600',
  in_progress: 'bg-blue-50 text-blue-700',
  completed: 'bg-emerald-50 text-emerald-800',
}

function StatusDotBadge({
  label,
  tone,
}: {
  label: string
  tone: string
}) {
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-medium',
        tone,
      )}
    >
      <span className="h-1.5 w-1.5 rounded-full bg-current opacity-80" />
      {label}
    </span>
  )
}

export function ClientProjectPortal({
  token,
  initial,
}: {
  token: string
  initial: PublicProjectView
}) {
  const [phases, setPhases] = useState<PublicProjectPhase[]>(initial.phases)

  const sortedPhases = useMemo(
    () => [...phases].sort((a, b) => a.order - b.order),
    [phases],
  )

  const completedCount = useMemo(
    () => sortedPhases.filter((p) => p.status === 'completed').length,
    [sortedPhases],
  )
  const progressPct = sortedPhases.length
    ? Math.round((completedCount / sortedPhases.length) * 100)
    : 0

  function appendComment(
    phaseId: string,
    comment: { id: string; authorName: string; body: string; createdAt: string },
  ) {
    setPhases((prev) =>
      prev.map((p) =>
        p.id === phaseId ? { ...p, comments: [...p.comments, comment] } : p,
      ),
    )
  }

  const orgName = initial.organizationName?.trim()
  const orgLogo = initial.organizationLogo?.trim()

  return (
    <div className="mx-auto max-w-2xl px-4 py-10">
      <header className="border-b border-border pb-6">
        <div className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
          <div className="flex min-w-0 flex-1 items-start gap-4">
            {orgLogo ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={orgLogo}
                alt=""
                className="h-12 max-w-[140px] shrink-0 object-contain object-left"
              />
            ) : null}
            <div className="min-w-0">
              <p className="text-sm font-medium text-accent">{portalCopy.brand}</p>
              <h1 className="mt-1 text-2xl font-bold text-text-primary">{initial.title}</h1>
              <p className="mt-2 text-text-secondary">
                {initial.clientDisplayName}
              </p>
            </div>
          </div>
          <StatusDotBadge
            label={projectLabel(initial.status)}
            tone={PROJECT_BADGE[initial.status] ?? 'bg-slate-100 text-slate-600'}
          />
        </div>
      </header>

      <section className="mt-8 rounded-card border border-border bg-surface p-4">
        <div className="flex flex-wrap items-end justify-between gap-2">
          <h2 className="text-lg font-semibold text-text-primary">{portalCopy.progressOverall}</h2>
          <span className="text-sm font-semibold text-accent">{progressPct}%</span>
        </div>
        <div className="mt-3 h-2 overflow-hidden rounded-full bg-surface-hover">
          <div
            className="h-full rounded-full bg-accent transition-[width] duration-500"
            style={{ width: `${progressPct}%` }}
          />
        </div>
        <p className="mt-2 text-xs text-text-secondary">
          {portalCopy.phaseProgressCounts
            .replace('{done}', String(completedCount))
            .replace('{total}', String(sortedPhases.length))}
        </p>
      </section>

      <section className="mt-8">
        <h2 className="text-lg font-semibold text-text-primary">{portalCopy.progressTitle}</h2>
        <ul className="relative mt-4 space-y-6 border-l-2 border-border pl-6">
          {sortedPhases.map((phase) => (
            <li key={phase.id} className="relative">
              <span
                className="absolute -left-[29px] top-2 h-3 w-3 rounded-full border-2 border-surface bg-accent"
                aria-hidden
              />
              <div className="rounded-card border border-border bg-surface p-4">
                <div className="flex flex-wrap items-baseline justify-between gap-2">
                  <h3 className="font-semibold text-text-primary">
                    {phase.order}. {phase.name}
                  </h3>
                  <StatusDotBadge
                    label={phaseLabel(phase.status)}
                    tone={PHASE_BADGE[phase.status] ?? 'bg-slate-100 text-slate-600'}
                  />
                </div>
                {phase.evidences.length > 0 && (
                  <p className="mt-2 text-xs text-text-secondary">
                    {phase.evidences.length} {portalCopy.photos}
                  </p>
                )}
                <PublicPhaseGallery evidences={phase.evidences} phaseName={phase.name} />
                {phase.comments.length > 0 && (
                  <div className="mt-4 space-y-2 border-t border-border pt-3">
                    <p className="text-xs font-medium text-text-secondary">{portalCopy.comments}</p>
                    {phase.comments.map((c) => (
                      <div key={c.id} className="rounded-lg bg-surface-hover px-3 py-2 text-sm">
                        <span className="font-medium text-text-primary">{c.authorName}</span>
                        <p className="mt-1 text-text-secondary">{c.body}</p>
                        <p className="mt-1 text-xs text-text-disabled">
                          {new Date(c.createdAt).toLocaleString()}
                        </p>
                      </div>
                    ))}
                  </div>
                )}
                <PublicCommentForm
                  token={token}
                  phaseId={phase.id}
                  onCreated={(c) => appendComment(phase.id, c)}
                />
              </div>
            </li>
          ))}
        </ul>
      </section>

      <PublicPendingInvoices invoices={initial.pendingInvoices} />

      <section className="mt-12 border-t border-border pt-8">
        <h2 className="text-lg font-semibold text-text-primary">{portalCopy.identifyTitle}</h2>
        <div className="mt-4">
          <PublicIdentifyForm token={token} />
        </div>
      </section>

      <footer className="mt-12 border-t border-border pt-8 text-center text-sm text-text-secondary">
        {orgName ? <p className="font-medium text-text-primary">{orgName}</p> : null}
        <p className={cn(orgName && 'mt-1')}>{portalCopy.footerThanks}</p>
        <p className="mt-2 text-xs text-text-disabled">{portalCopy.brand}</p>
      </footer>
    </div>
  )
}
