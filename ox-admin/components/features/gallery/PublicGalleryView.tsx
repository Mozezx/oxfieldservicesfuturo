'use client'

import { useMemo, useState } from 'react'
import { Building2, Link2Off, X } from 'lucide-react'
import { cn } from '@/lib/utils/cn'

export type PublicGalleryPhase = {
  id: string
  name: string
  status?: string
  evidences: Array<{ id: string; fileUrl: string }>
}

export type PublicGalleryData = {
  org?: {
    name?: string | null
    logoUrl?: string | null
  } | null
  project?: {
    title?: string | null
    completedAt?: string | null
  } | null
  phases?: PublicGalleryPhase[]
}

export function PublicGalleryView({
  data,
  isInvalid = false,
}: {
  data: PublicGalleryData | null
  isInvalid?: boolean
}) {
  const [lightboxUrl, setLightboxUrl] = useState<string | null>(null)
  const phases = useMemo(() => data?.phases ?? [], [data?.phases])

  if (isInvalid || !data) {
    return (
      <main className="mx-auto flex min-h-screen max-w-4xl flex-col items-center justify-center px-4 py-8 text-center">
        <Link2Off className="mb-4 h-16 w-16 text-gray-400" />
        <h1 className="text-xl font-semibold text-gray-800">Link expirado ou invalido</h1>
        <p className="mt-2 text-sm text-gray-500">Este link nao esta mais disponivel.</p>
      </main>
    )
  }

  return (
    <main className="mx-auto max-w-4xl px-4 py-8">
      <header className="mb-8 border-b border-gray-200 pb-6">
        <div className="flex items-center gap-3">
          {data.org?.logoUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={data.org.logoUrl}
              alt={data.org.name ?? 'Organization logo'}
              className="h-12 w-12 rounded-md object-cover"
            />
          ) : (
            <div className="flex h-12 w-12 items-center justify-center rounded-md bg-gray-100">
              <Building2 className="h-6 w-6 text-gray-500" />
            </div>
          )}
          <div>
            <h1 className="text-2xl font-bold text-gray-900">{data.org?.name ?? 'Organization'}</h1>
            <p className="text-base text-gray-600">{data.project?.title ?? 'Projeto'}</p>
          </div>
        </div>
      </header>

      <section>
        {phases.map((phase) => (
          <div key={phase.id} className="mt-6 border-t border-gray-200 pt-6 first:mt-0 first:border-t-0 first:pt-0">
            <div className="mb-3 flex items-center justify-between gap-2">
              <h2 className="text-lg font-semibold text-gray-900">{phase.name}</h2>
              <span
                className={cn(
                  'inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-xs',
                  phase.status === 'completed'
                    ? 'bg-blue-50 text-blue-700'
                    : 'bg-slate-100 text-slate-600',
                )}
              >
                <span className="h-1.5 w-1.5 rounded-full bg-current" />
                {phase.status === 'completed' ? 'Concluída' : 'Pendente'}
              </span>
            </div>
            <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
              {phase.evidences.map((evidence) => (
                <button
                  key={evidence.id}
                  type="button"
                  onClick={() => setLightboxUrl(evidence.fileUrl)}
                  className="overflow-hidden rounded-md"
                >
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img
                    src={evidence.fileUrl}
                    alt=""
                    className="aspect-square w-full cursor-pointer object-cover transition-opacity hover:opacity-90"
                  />
                </button>
              ))}
            </div>
          </div>
        ))}
      </section>

      <footer className="mt-12 text-center text-xs text-gray-400">Powered by OxField</footer>

      {lightboxUrl && (
        <div
          role="button"
          tabIndex={0}
          onClick={() => setLightboxUrl(null)}
          onKeyDown={(event) => {
            if (event.key === 'Escape') setLightboxUrl(null)
          }}
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/85 p-4"
        >
          <button
            type="button"
            onClick={() => setLightboxUrl(null)}
            className="absolute right-4 top-4 rounded-full bg-white/10 p-2 text-white"
            aria-label="Close image"
          >
            <X className="h-5 w-5" />
          </button>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={lightboxUrl} alt="" className="max-h-[90vh] max-w-full rounded-md object-contain" />
        </div>
      )}
    </main>
  )
}
