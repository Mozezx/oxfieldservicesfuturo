'use client'

import { useCallback, useEffect, useMemo, useState } from 'react'
import { ChevronLeft, ChevronRight, X } from 'lucide-react'

type Ev = { id: string; url: string; type: string }

function isImage(t: string, url: string) {
  return t.startsWith('image/') || /\.(jpe?g|png|gif|webp|bmp)(\?|$)/i.test(url)
}

export function PublicPhaseGallery({
  evidences,
  phaseName,
}: {
  evidences: Ev[]
  phaseName: string
}) {
  const images = useMemo(() => evidences.filter((e) => isImage(e.type, e.url)), [evidences])
  const [activeId, setActiveId] = useState<string | null>(null)

  const close = useCallback(() => setActiveId(null), [])
  const active = images.find((e) => e.id === activeId)
  const activeIndex = active ? images.findIndex((e) => e.id === activeId) : -1

  useEffect(() => {
    if (!activeId) return
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') close()
      if (e.key === 'ArrowLeft' && activeIndex > 0) {
        setActiveId(images[activeIndex - 1]!.id)
      }
      if (e.key === 'ArrowRight' && activeIndex >= 0 && activeIndex < images.length - 1) {
        setActiveId(images[activeIndex + 1]!.id)
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [activeId, close, activeIndex, images])

  if (images.length === 0) return null

  return (
    <div className="mt-2">
      <div className="flex flex-wrap gap-2">
        {images.map((ev) => (
          <button
            key={ev.id}
            type="button"
            onClick={() => setActiveId(ev.id)}
            className="relative h-16 w-16 overflow-hidden rounded-lg border border-border bg-surface-hover focus:outline-none focus:ring-2 focus:ring-accent"
          >
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={ev.url} alt="" className="h-full w-full object-cover" />
          </button>
        ))}
      </div>

      {active && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/80 p-4"
          role="dialog"
          aria-label={phaseName}
          onClick={close}
        >
          {activeIndex > 0 && (
            <button
              type="button"
              className="absolute left-2 top-1/2 z-10 -translate-y-1/2 rounded-full bg-white/10 p-2 text-white hover:bg-white/20 sm:left-4"
              onClick={(e) => {
                e.stopPropagation()
                setActiveId(images[activeIndex - 1]!.id)
              }}
              aria-label="Previous"
            >
              <ChevronLeft className="h-6 w-6" />
            </button>
          )}
          {activeIndex >= 0 && activeIndex < images.length - 1 && (
            <button
              type="button"
              className="absolute right-2 top-1/2 z-10 -translate-y-1/2 rounded-full bg-white/10 p-2 text-white hover:bg-white/20 sm:right-4"
              onClick={(e) => {
                e.stopPropagation()
                setActiveId(images[activeIndex + 1]!.id)
              }}
              aria-label="Next"
            >
              <ChevronRight className="h-6 w-6" />
            </button>
          )}
          <button
            type="button"
            className="absolute right-4 top-4 rounded-full bg-white/10 p-2 text-white hover:bg-white/20"
            onClick={close}
            aria-label="Close"
          >
            <X className="h-5 w-5" />
          </button>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={active.url}
            alt=""
            className="max-h-[85vh] max-w-full rounded-lg object-contain"
            onClick={(e) => e.stopPropagation()}
          />
          <p className="absolute bottom-4 left-0 right-0 text-center text-sm text-white/80">
            {activeIndex + 1} / {images.length}
          </p>
        </div>
      )}
    </div>
  )
}
