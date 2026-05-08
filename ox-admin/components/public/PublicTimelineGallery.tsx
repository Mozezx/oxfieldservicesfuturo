'use client'

import { useCallback, useEffect, useMemo, useState } from 'react'
import { ChevronLeft, ChevronRight, X } from 'lucide-react'
import type { PublicProjectPhase } from './types'
import { portalCopy } from './labels'

type FlatItem = {
  id: string
  url: string
  type: string
  uploadedAt: string
  phaseName: string
}

type DayGroup = {
  /** YYYY-MM-DD */
  key: string
  /** Display label */
  label: string
  items: FlatItem[]
}

function isImage(t: string, url: string) {
  return t.startsWith('image/') || /\.(jpe?g|png|gif|webp|bmp)(\?|$)/i.test(url)
}

function dayKey(iso: string): string {
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return iso.slice(0, 10)
  const y = d.getFullYear()
  const m = String(d.getMonth() + 1).padStart(2, '0')
  const day = String(d.getDate()).padStart(2, '0')
  return `${y}-${m}-${day}`
}

function dayLabel(iso: string): string {
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return iso.slice(0, 10)
  const now = new Date()
  const sameYear = d.getFullYear() === now.getFullYear()
  return d.toLocaleDateString(undefined, {
    day: 'numeric',
    month: 'long',
    ...(sameYear ? {} : { year: 'numeric' }),
  })
}

function formatPhotoCaptionDate(iso: string): string {
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return ''
  const now = new Date()
  const sameYear = d.getFullYear() === now.getFullYear()
  return d.toLocaleDateString(undefined, {
    day: 'numeric',
    month: 'short',
    ...(sameYear ? {} : { year: 'numeric' }),
  })
}

/**
 * Photo timeline grouped by day, CompanyCam-inspired:
 *  - Date header per group
 *  - Asymmetric 3-column collage (1 hero + smaller tiles)
 *  - Unified lightbox with prev/next across the entire timeline
 */
export function PublicTimelineGallery({ phases }: { phases: PublicProjectPhase[] }) {
  const allImages = useMemo<FlatItem[]>(() => {
    const flat: FlatItem[] = []
    for (const ph of phases) {
      for (const ev of ph.evidences) {
        if (!isImage(ev.type, ev.url)) continue
        flat.push({
          id: ev.id,
          url: ev.url,
          type: ev.type,
          uploadedAt: ev.uploadedAt,
          phaseName: ph.name,
        })
      }
    }
    flat.sort((a, b) => (a.uploadedAt < b.uploadedAt ? 1 : a.uploadedAt > b.uploadedAt ? -1 : 0))
    return flat
  }, [phases])

  const groups = useMemo<DayGroup[]>(() => {
    const map = new Map<string, FlatItem[]>()
    for (const item of allImages) {
      const k = dayKey(item.uploadedAt)
      const arr = map.get(k)
      if (arr) arr.push(item)
      else map.set(k, [item])
    }
    return Array.from(map.entries()).map(([key, items]) => ({
      key,
      label: items[0] ? dayLabel(items[0].uploadedAt) : key,
      items,
    }))
  }, [allImages])

  const [activeIndex, setActiveIndex] = useState<number | null>(null)
  const close = useCallback(() => setActiveIndex(null), [])
  const total = allImages.length
  const active = activeIndex !== null ? allImages[activeIndex] : null
  const activeCaptionDate = active ? formatPhotoCaptionDate(active.uploadedAt) : ''

  useEffect(() => {
    if (activeIndex === null) return
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') close()
      if (e.key === 'ArrowLeft' && activeIndex > 0) setActiveIndex(activeIndex - 1)
      if (e.key === 'ArrowRight' && activeIndex < total - 1) setActiveIndex(activeIndex + 1)
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [activeIndex, close, total])

  if (allImages.length === 0) {
    return (
      <div className="rounded-card border border-dashed border-border bg-surface px-6 py-12 text-center">
        <p className="text-base font-medium text-text-primary">{portalCopy.emptyTimelineTitle}</p>
        <p className="mt-1 text-sm text-text-secondary">{portalCopy.emptyTimelineSubtitle}</p>
      </div>
    )
  }

  let runningIndex = 0
  return (
    <div className="space-y-16">
      {groups.map((g) => {
        const offset = runningIndex
        runningIndex += g.items.length
        return (
          <section key={g.key}>
            <h2 className="mb-3 text-sm font-normal text-slate-400">{g.label}</h2>
            <div>
              <CollageGrid
                items={g.items}
                onOpen={(localIdx) => setActiveIndex(offset + localIdx)}
              />
            </div>
          </section>
        )
      })}

      {active && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/90 p-4"
          role="dialog"
          aria-label={active.phaseName}
          onClick={close}
        >
          {activeIndex !== null && activeIndex > 0 && (
            <button
              type="button"
              className="absolute left-2 top-1/2 z-10 -translate-y-1/2 rounded-full bg-white/10 p-2 text-white hover:bg-white/20 sm:left-6"
              onClick={(e) => {
                e.stopPropagation()
                setActiveIndex(activeIndex - 1)
              }}
              aria-label="Previous"
            >
              <ChevronLeft className="h-6 w-6" />
            </button>
          )}
          {activeIndex !== null && activeIndex < total - 1 && (
            <button
              type="button"
              className="absolute right-2 top-1/2 z-10 -translate-y-1/2 rounded-full bg-white/10 p-2 text-white hover:bg-white/20 sm:right-6"
              onClick={(e) => {
                e.stopPropagation()
                setActiveIndex(activeIndex + 1)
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
            className="max-h-[88vh] max-w-full rounded-lg object-contain sm:max-w-5xl"
            onClick={(e) => e.stopPropagation()}
          />
          <div className="absolute bottom-4 left-0 right-0 px-4 text-center text-xs text-white/90">
            <p className="font-medium">{active.phaseName}</p>
            {activeCaptionDate && <p className="mt-1 text-white/70">{activeCaptionDate}</p>}
            <p className="mt-1 text-white/60">
              {(activeIndex ?? 0) + 1} / {total}
            </p>
          </div>
        </div>
      )}
    </div>
  )
}

function CollageGrid({
  items,
  onOpen,
}: {
  items: FlatItem[]
  onOpen: (index: number) => void
}) {
  if (items.length === 0) return null
  if (items.length === 1) {
    return (
      <Tile
        item={items[0]!}
        onClick={() => onOpen(0)}
        className="aspect-square w-full"
      />
    )
  }
  if (items.length === 2) {
    return (
      <div className="grid grid-cols-2 gap-3">
        {items.map((it, i) => (
          <Tile key={it.id} item={it} onClick={() => onOpen(i)} className="aspect-square" />
        ))}
      </div>
    )
  }
  if (items.length === 3) {
    return (
      <div className="grid grid-cols-3 gap-3">
        {items.map((it, i) => (
          <Tile key={it.id} item={it} onClick={() => onOpen(i)} className="aspect-square" />
        ))}
      </div>
    )
  }

  const [hero, ...rest] = items
  const gridItems = rest.slice(0, 5)
  const overflow = items.length - 1 - gridItems.length
  return (
    <div className="space-y-3">
      <Tile
        item={hero!}
        onClick={() => onOpen(0)}
        className="aspect-[4/3] w-full"
      />
      <div className="grid grid-cols-3 gap-3">
        {gridItems.map((it, i) => {
          const isLast = i === gridItems.length - 1
          const showOverflow = isLast && overflow > 0
          return (
            <Tile
              key={it.id}
              item={it}
              onClick={() => onOpen(i + 1)}
              className="aspect-square"
              overlay={showOverflow ? `+${overflow}` : undefined}
            />
          )
        })}
      </div>
    </div>
  )
}

function Tile({
  item,
  onClick,
  className,
  overlay,
}: {
  item: FlatItem
  onClick: () => void
  className?: string
  overlay?: string
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`group relative overflow-hidden rounded-xl bg-surface-hover focus:outline-none focus:ring-2 focus:ring-accent ${className ?? ''}`}
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={item.url}
        alt=""
        className="h-full w-full object-cover transition-transform duration-300 group-hover:scale-[1.02]"
        loading="lazy"
      />
      {overlay && (
        <div className="absolute inset-0 flex items-center justify-center bg-black/45 text-lg font-semibold text-white">
          {overlay}
        </div>
      )}
    </button>
  )
}
