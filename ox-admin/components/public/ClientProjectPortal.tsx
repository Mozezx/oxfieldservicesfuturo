'use client'

import { useState } from 'react'
import type { PublicProjectView } from './types'
import { portalCopy } from './labels'
import { PublicTimelineGallery } from './PublicTimelineGallery'
import { PublicCommentForm } from './PublicCommentForm'
import { PublicPendingInvoices } from './PublicPendingInvoices'
import { PublicIdentifyForm } from './PublicIdentifyForm'

const OX_FOOTER_URL =
  'https://oxfieldservices.com?utm_source=public_timeline&utm_medium=footer'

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
  const [showIdentify, setShowIdentify] = useState(false)

  const orgName = initial.organizationName?.trim() || portalCopy.sharedSubtitleFallback
  const orgLogo = initial.organizationLogo?.trim()
  const createdLabel = formatCreatedDate(initial.createdAt)
  const location = initial.location?.trim()

  const firstPhase = initial.phases.find((p) => p.evidences.length > 0) ?? initial.phases[0]

  const totalPhases = initial.phases.length
  const donePhases = initial.phases.filter((p) => p.status === 'completed').length
  const showPhaseProgress = totalPhases > 1
  const progressCaption = portalCopy.phaseProgressCounts
    .replace('{done}', String(donePhases))
    .replace('{total}', String(totalPhases))

  return (
    <div className="min-h-screen">
      {/* ───── Sharing banner (full width) ───── */}
      <div className="border-b border-slate-100 bg-slate-50">
        <div className="mx-auto flex max-w-3xl flex-wrap items-center gap-3 px-4 py-3 sm:py-3.5">
          {orgLogo ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={orgLogo}
              alt=""
              className="h-8 max-w-[140px] shrink-0 object-contain object-left"
            />
          ) : (
            <span className="text-sm font-semibold text-slate-800">{portalCopy.brand}</span>
          )}
          <p className="min-w-0 flex-1 text-sm text-slate-600">
            <span className="font-medium text-slate-800">{orgName}</span>{' '}
            {portalCopy.sharedSubtitle}
          </p>
        </div>
      </div>

      <div className="mx-auto max-w-3xl px-4 py-8 sm:py-12">
        {/* ───── Header: metadata + title ───── */}
        <header className="space-y-0">
          <div className="space-y-0 pt-2">
            {(createdLabel || location) && (
              <p className="text-sm text-slate-400">
                {createdLabel && (
                  <span>
                    {portalCopy.createdLabel} {createdLabel}
                  </span>
                )}
                {createdLabel && location && <span className="mx-2">•</span>}
                {location && <span>{location}</span>}
              </p>
            )}
            <h1 className="mt-1 text-3xl font-bold leading-tight text-text-primary sm:text-4xl">
              {initial.title}
            </h1>
          </div>

          {showPhaseProgress && (
            <div className="mt-4">
              <div className="flex h-1.5 w-full overflow-hidden rounded-full bg-slate-200">
                {initial.phases.map((ph) => (
                  <div
                    key={ph.id}
                    className={
                      ph.status === 'completed'
                        ? 'min-w-0 flex-1 bg-green-500'
                        : 'min-w-0 flex-1 bg-slate-200'
                    }
                  />
                ))}
              </div>
              <p className="mt-2 text-sm text-slate-500">{progressCaption}</p>
            </div>
          )}
        </header>

        {/* ───── Photo timeline ───── */}
        <main className="mt-10">
          <PublicTimelineGallery phases={initial.phases} />
        </main>

        <PublicPendingInvoices invoices={initial.pendingInvoices} />

        {/* ───── Send a message (collapsed CTA) ───── */}
        {firstPhase && !messageDone && (
          <section className="mt-16 sm:mt-20">
            {!showMessage ? (
              <div className="flex justify-center">
                <button
                  type="button"
                  onClick={() => setShowMessage(true)}
                  className="inline-flex items-center gap-2 text-sm text-slate-600 underline-offset-4 hover:text-slate-900 hover:underline"
                >
                  <span aria-hidden>💬</span>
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

        {/* ───── Identify / get updates (collapsed by default) ───── */}
        <section className="mt-16 sm:mt-20">
          {!showIdentify ? (
            <div className="flex justify-center">
              <button
                type="button"
                onClick={() => setShowIdentify(true)}
                className="text-sm text-slate-600 underline-offset-4 hover:text-slate-900 hover:underline"
              >
                {portalCopy.identifyExpandCta}
              </button>
            </div>
          ) : (
            <div className="space-y-4">
              <h2 className="text-lg font-semibold text-text-primary">{portalCopy.identifyTitle}</h2>
              <PublicIdentifyForm token={token} />
            </div>
          )}
        </section>

        {/* ───── Footer ───── */}
        <footer className="mt-20 flex flex-col items-center gap-2 text-center">
          <p className="text-xs text-text-secondary">{portalCopy.poweredBy}</p>
          <a
            href={OX_FOOTER_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="text-sm font-semibold text-text-primary transition-opacity hover:opacity-70"
          >
            {portalCopy.brand}
          </a>
        </footer>
      </div>
    </div>
  )
}
