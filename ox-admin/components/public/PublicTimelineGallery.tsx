'use client'

import { useCallback, useEffect, useMemo, useState } from 'react'
import { ChevronLeft, ChevronRight, Play, X } from 'lucide-react'
import type { PublicProjectPhase } from './types'
import { portalCopy } from './labels'
import {
  portalDayHeading,
  portalDayKey,
  portalPhotoCaptionDate,
} from './portalDates'

type FlatItem = {
  id: string
  url: string
  type: string
  uploadedAt: string
  phaseName: string
  kind: 'image' | 'video'
}

type DayGroup = {
  /** YYYY-MM-DD */
  key: string
  /** Display label */
  label: string
  items: FlatItem[]
}

function isImage(t: string, url: string) {
  const mime = (t || '').toLowerCase()
  if (mime.startsWith('video/')) return false
  if (mime.startsWith('image/')) return true
  if (/\.(jpe?g|png|gif|webp|bmp|heic|heif|avif)(\?|#|$)/i.test(url)) return true
  try {
    const path = decodeURIComponent(new URL(url).pathname)
    if (/\.(jpe?g|png|gif|webp|bmp|heic|heif|avif)$/i.test(path)) return true
  } catch {
    /* ignore */
  }
  return false
}

function isVideo(t: string, url: string) {
  const mime = (t || '').toLowerCase()
  if (mime.startsWith('video/')) return true
  if (/\.(mp4|webm|m4v|mov)(\?|#|$)/i.test(url)) return true
  try {
    const path = decodeURIComponent(new URL(url).pathname)
    if (/\.(mp4|webm|m4v|mov)$/i.test(path)) return true
  } catch {
    /* ignore */
  }
  return false
}

function mediaKind(type: string, url: string): 'image' | 'video' | null {
  if (isVideo(type, url)) return 'video'
  if (isImage(type, url)) return 'image'
  return null
}

/** Nudge first frame for grid thumbnails (ignored by many CDNs; harmless if ignored). */
function videoThumbSrc(url: string) {
  const base = url.replace(/#.*$/, '')
  return `${base}#t=0.05`
}

/**
 * Photo + video timeline grouped by day:
 *  - Date header per group
 *  - Collage tiles (images + video thumbs with play icon)
 *  - Lightbox: <img> or <video controls>
 */
export function PublicTimelineGallery({
  phases,
  directEvidences = [],
}: {
  phases: PublicProjectPhase[]
  directEvidences?: Array<{ id: string; url: string; type: string; uploadedAt: string }>
}) {
  const allItems = useMemo<FlatItem[]>(() => {
    const flat: FlatItem[] = []
    const push = (
      ev: { id: string; url: string; type: string; uploadedAt: string },
      phaseName: string,
    ) => {
      const kind = mediaKind(ev.type, ev.url)
      if (!kind) return
      flat.push({
        id: ev.id,
        url: ev.url,
        type: ev.type,
        uploadedAt: ev.uploadedAt,
        phaseName,
        kind,
      })
    }
    for (const ev of directEvidences) {
      push(ev, portalCopy.directEvidencePhaseLabel)
    }
    for (const ph of phases) {
      for (const ev of ph.evidences) {
        push(ev, ph.name)
      }
    }
    flat.sort((a, b) => (a.uploadedAt < b.uploadedAt ? 1 : a.uploadedAt > b.uploadedAt ? -1 : 0))
    return flat
  }, [phases, directEvidences])

  const groups = useMemo<DayGroup[]>(() => {
    const map = new Map<string, FlatItem[]>()
    for (const item of allItems) {
      const k = portalDayKey(item.uploadedAt)
      const arr = map.get(k)
      if (arr) arr.push(item)
      else map.set(k, [item])
    }
    return Array.from(map.entries()).map(([key, items]) => ({
      key,
      label: items[0] ? portalDayHeading(items[0].uploadedAt) : key,
      items,
    }))
  }, [allItems])

  const [activeIndex, setActiveIndex] = useState<number | null>(null)
  const close = useCallback(() => setActiveIndex(null), [])
  const total = allItems.length
  const active = activeIndex !== null ? allItems[activeIndex] : null
  const activeCaptionDate = active ? portalPhotoCaptionDate(active.uploadedAt) : ''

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

  if (allItems.length === 0) {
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
          {active.kind === 'video' ? (
            // eslint-disable-next-line jsx-a11y/media-has-caption
            <video
              key={active.url}
              src={active.url}
              controls
              playsInline
              className="max-h-[88vh] max-w-full rounded-lg sm:max-w-5xl"
              onClick={(e) => e.stopPropagation()}
            />
          ) : (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img
              src={active.url}
              alt=""
              className="max-h-[88vh] max-w-full rounded-lg object-contain sm:max-w-5xl"
              onClick={(e) => e.stopPropagation()}
            />
          )}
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
      {item.kind === 'video' ? (
        <>
          {/* eslint-disable-next-line jsx-a11y/media-has-caption */}
          <video
            src={videoThumbSrc(item.url)}
            muted
            playsInline
            preload="metadata"
            className="pointer-events-none h-full w-full object-cover transition-transform duration-300 group-hover:scale-[1.02]"
          />
          <div className="pointer-events-none absolute inset-0 flex items-center justify-center bg-black/25 transition-colors group-hover:bg-black/35">
            <Play className="h-10 w-10 text-white drop-shadow-md" strokeWidth={1.25} aria-hidden />
          </div>
        </>
      ) : (
        /* eslint-disable-next-line @next/next/no-img-element */
        <img
          src={item.url}
          alt=""
          className="h-full w-full object-cover transition-transform duration-300 group-hover:scale-[1.02]"
          loading="lazy"
        />
      )}
      {overlay && (
        <div className="absolute inset-0 flex items-center justify-center bg-black/45 text-lg font-semibold text-white">
          {overlay}
        </div>
      )}
    </button>
  )
}
