'use client'

import { useState } from 'react'
import type { PublicProjectView } from './types'
import { portalCopy } from './labels'
import { PublicTimelineGallery } from './PublicTimelineGallery'
import { PublicCommentForm } from './PublicCommentForm'
import { PublicPendingInvoices } from './PublicPendingInvoices'
import { PublicIdentifyForm } from './PublicIdentifyForm'

function formatCreatedDate(iso?: string | null): string | null {
  if (!iso) return null
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return null
  return d.toLocaleDateString(undefined, {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  })
}

export function ClientProjectPortal({
  token,
  initial,
}: {
  token: string
  initial: PublicProjectView
}) {
  const [showMessage, setShowMessage] = useState(false)
  const [messageDone, setMessageDone] = useState(false)

  const orgName = initial.organizationName?.trim() || portalCopy.sharedSubtitleFallback
  const orgLogo = initial.organizationLogo?.trim()
  const createdLabel = formatCreatedDate(initial.createdAt)
  const location = initial.location?.trim()

  const firstPhase = initial.phases.find((p) => p.evidences.length > 0) ?? initial.phases[0]

  return (
    <div className="min-h-screen bg-content-bg">
      <div className="mx-auto max-w-3xl px-4 py-8 sm:py-12">
        {/* ───── Header ───── */}
        <header className="space-y-4">
          <div className="flex flex-col gap-3 border-b border-border pb-6 sm:flex-row sm:items-center sm:justify-between">
            <div className="flex items-center gap-3">
              {orgLogo ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img
                  src={orgLogo}
                  alt=""
                  className="h-9 max-w-[140px] object-contain object-left"
                />
              ) : (
                <span className="text-base font-semibold text-text-primary">
                  {portalCopy.brand}
                </span>
              )}
            </div>
            <p className="text-sm text-text-secondary">
              <span className="font-medium text-text-primary">{orgName}</span>{' '}
              {portalCopy.sharedSubtitle}
            </p>
          </div>

          <div className="space-y-2 pt-4">
            {(createdLabel || location) && (
              <p className="text-xs uppercase tracking-wide text-text-secondary">
                {createdLabel && (
                  <span>
                    {portalCopy.createdLabel} {createdLabel}
                  </span>
                )}
                {createdLabel && location && <span className="mx-2">•</span>}
                {location && <span>{location}</span>}
              </p>
            )}
            <h1 className="text-3xl font-bold leading-tight text-text-primary sm:text-4xl">
              {initial.title}
            </h1>
          </div>
        </header>

        {/* ───── Photo timeline (heart of the page) ───── */}
        <main className="mt-10">
          <PublicTimelineGallery phases={initial.phases} />
        </main>

        {/* ───── Pending invoices (kept for OX, hidden when none) ───── */}
        <PublicPendingInvoices invoices={initial.pendingInvoices} />

        {/* ───── Send a message (collapsed CTA) ───── */}
        {firstPhase && !messageDone && (
          <section className="mt-12 border-t border-border pt-8">
            {!showMessage ? (
              <div className="flex justify-center">
                <button
                  type="button"
                  onClick={() => setShowMessage(true)}
                  className="rounded-full border border-border bg-surface px-5 py-2 text-sm font-medium text-text-primary hover:bg-surface-hover"
                >
                  {portalCopy.sendMessageCta}
                </button>
              </div>
            ) : (
              <div className="space-y-3">
                <div className="flex items-center justify-between">
                  <p className="text-sm font-semibold text-text-primary">
                    {portalCopy.sendMessageCta}
                  </p>
                  <button
                    type="button"
                    onClick={() => setShowMessage(false)}
                    className="text-xs text-text-secondary hover:text-text-primary"
                  >
                    {portalCopy.closeMessage}
                  </button>
                </div>
                <PublicCommentForm
                  token={token}
                  phaseId={firstPhase.id}
                  onCreated={() => {
                    setMessageDone(true)
                    setShowMessage(false)
                  }}
                />
              </div>
            )}
          </section>
        )}

        {/* ───── Identify form (subtle) ───── */}
        <section className="mt-12 border-t border-border pt-8">
          <h2 className="text-lg font-semibold text-text-primary">{portalCopy.identifyTitle}</h2>
          <div className="mt-4">
            <PublicIdentifyForm token={token} />
          </div>
        </section>

        {/* ───── Footer ───── */}
        <footer className="mt-16 flex flex-col items-center gap-2 border-t border-border pt-8 text-center">
          <p className="text-xs text-text-secondary">{portalCopy.poweredBy}</p>
          {orgLogo ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={orgLogo}
              alt={initial.organizationName ?? ''}
              className="h-6 max-w-[140px] object-contain"
            />
          ) : (
            <p className="text-sm font-semibold text-text-primary">{portalCopy.brand}</p>
          )}
        </footer>
      </div>
    </div>
  )
}
