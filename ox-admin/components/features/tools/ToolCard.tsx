'use client'

import { useState } from 'react'
import { Link } from '@/i18n/navigation'
import { useLocale, useTranslations } from 'next-intl'
import { Tag } from 'lucide-react'
import type { Tool } from '@/lib/queries/useTools'
import { formatToolPrice } from '@/lib/queries/useTools'
import { cn } from '@/lib/utils/cn'
import { ToolCatalogImage } from '@/components/features/tools/ToolCatalogImage'
import { ToolMonogram } from '@/components/features/tools/ToolMonogram'

type ToolCardMode = 'checkout' | 'store'

type Props = {
  tool: Tool
  mode?: ToolCardMode
  href?: string
  /** Índice no grid — usado para escalonar a animação de entrada. */
  index?: number
}

export function ToolCard({ tool, mode = 'checkout', href, index = 0 }: Props) {
  const t = useTranslations(mode === 'store' ? 'storeWorkerPage' : 'toolsPage')
  const tTools = useTranslations('toolsPage')
  const locale = useLocale()
  const [imgError, setImgError] = useState(false)

  const active = tool.checkouts?.[0]
  const busy = !!active
  const linkHref = href ?? (mode === 'store' ? `/store-worker/catalog/${tool.id}` : `/tools/${tool.id}`)
  const price = formatToolPrice(tool.price, locale)
  const stock = tool.stock ?? 0
  const isInactive = tool.active === false
  const isLowStock = stock > 0 && stock <= 5
  const isOutOfStock = stock <= 0
  const showImage = !!tool.imageUrl && !imgError

  return (
    <Link
      href={linkHref}
      style={{ animationDelay: `${Math.min(index, 11) * 40}ms` }}
      className={cn(
        'group relative flex animate-fade-in-up flex-col overflow-hidden rounded-card border border-border bg-surface',
        'shadow-sm transition-all duration-200 ease-out',
        'hover:-translate-y-0.5 hover:border-accent/50 hover:shadow-lg',
        'focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/50',
        isInactive && mode === 'store' && 'opacity-70',
      )}
    >
      {/* Media */}
      <div className="relative aspect-[4/3] overflow-hidden">
        {showImage ? (
          <ToolCatalogImage
            src={tool.imageUrl as string}
            alt={tool.name}
            fill
            className="object-cover transition-transform duration-300 ease-out group-hover:scale-[1.04]"
            onError={() => setImgError(true)}
          />
        ) : (
          <ToolMonogram name={tool.name} mode={mode} />
        )}

        {/* Category chip */}
        {tool.category?.name ? (
          <span className="absolute left-2.5 top-2.5 inline-flex items-center gap-1 rounded-full border border-border/60 bg-surface/85 px-2 py-0.5 text-[11px] font-medium text-text-secondary backdrop-blur-sm">
            <Tag className="h-3 w-3 shrink-0" />
            <span className="max-w-[110px] truncate">{tool.category.name}</span>
          </span>
        ) : null}

        {/* Status / badges */}
        {mode === 'store' ? (
          <div className="absolute right-2.5 top-2.5 flex flex-wrap justify-end gap-1">
            {isInactive ? (
              <span className="rounded-full bg-surface/85 px-2 py-0.5 text-[11px] font-medium text-text-secondary backdrop-blur-sm">
                {t('inactiveBadge')}
              </span>
            ) : null}
            {isOutOfStock ? (
              <span className="rounded-full bg-error-muted px-2 py-0.5 text-[11px] font-semibold text-error backdrop-blur-sm">
                {t('outOfStock')}
              </span>
            ) : isLowStock ? (
              <span className="rounded-full bg-warning-muted px-2 py-0.5 text-[11px] font-semibold text-warning backdrop-blur-sm">
                {t('lowStockBadge')}
              </span>
            ) : null}
          </div>
        ) : (
          <span
            className={cn(
              'absolute bottom-2.5 right-2.5 inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[11px] font-semibold backdrop-blur-sm',
              busy ? 'bg-warning-muted text-warning' : 'bg-success-muted text-success',
            )}
          >
            <span className={cn('h-1.5 w-1.5 rounded-full', busy ? 'bg-warning' : 'bg-success')} />
            {busy ? tTools('inUse') : tTools('free')}
          </span>
        )}
      </div>

      {/* Body */}
      <div className="flex flex-1 flex-col gap-1 p-3.5">
        <p className="line-clamp-2 text-sm font-semibold leading-snug text-text-primary transition-colors group-hover:text-accent">
          {tool.name}
        </p>
        {tool.brand ? (
          <p className="truncate text-xs text-text-secondary">{tool.brand}</p>
        ) : null}

        {mode === 'store' ? (
          <div className="mt-auto flex items-center justify-between gap-2 pt-2">
            <span className="text-sm font-bold text-text-primary">{price}</span>
            <span className="text-xs text-text-secondary">
              {t('stockLabel')}: <span className="font-medium text-text-primary">{stock}</span>
            </span>
          </div>
        ) : (
          <p className="mt-auto truncate pt-2 text-xs text-text-secondary">
            {busy && active ? (
              <span className="font-medium text-warning">
                {tTools('by', { name: active.worker.user.name })}
              </span>
            ) : (
              tTools('free')
            )}
          </p>
        )}
      </div>
    </Link>
  )
}
