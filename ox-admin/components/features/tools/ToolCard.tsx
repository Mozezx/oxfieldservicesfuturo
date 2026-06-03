'use client'

import { Link } from '@/i18n/navigation'
import { useLocale, useTranslations } from 'next-intl'
import type { Tool } from '@/lib/queries/useTools'
import { formatToolPrice } from '@/lib/queries/useTools'
import { cn } from '@/lib/utils/cn'
import { ToolCatalogImage } from '@/components/features/tools/ToolCatalogImage'

type ToolCardMode = 'checkout' | 'store'

type Props = {
  tool: Tool
  mode?: ToolCardMode
  href?: string
}

export function ToolCard({ tool, mode = 'checkout', href }: Props) {
  const t = useTranslations(mode === 'store' ? 'storeWorkerPage' : 'toolsPage')
  const tTools = useTranslations('toolsPage')
  const locale = useLocale()
  const active = tool.checkouts?.[0]
  const busy = !!active
  const linkHref = href ?? (mode === 'store' ? `/store-worker/catalog/${tool.id}` : `/tools/${tool.id}`)
  const price = formatToolPrice(tool.price, locale)
  const stock = tool.stock ?? 0
  const isInactive = tool.active === false
  const isLowStock = stock > 0 && stock <= 5
  const isOutOfStock = stock <= 0

  return (
    <Link
      href={linkHref}
      className={cn(
        'block rounded-xl border border-border bg-surface overflow-hidden shadow-sm',
        'hover:border-accent/40 transition-colors',
        isInactive && mode === 'store' && 'opacity-70',
      )}
    >
      <div className="aspect-[4/3] relative bg-surface-hover">
        {tool.imageUrl ? (
          <ToolCatalogImage
            src={tool.imageUrl}
            alt=""
            fill
            className="object-cover"
            sizes="(max-width: 768px) 100vw, 280px"
          />
        ) : (
          <div className="absolute inset-0 flex items-center justify-center text-text-secondary text-sm">
            —
          </div>
        )}
        {mode === 'store' ? (
          <div className="absolute top-2 left-2 flex flex-wrap gap-1">
            {isInactive ? (
              <span className="px-2 py-0.5 rounded text-xs font-medium bg-surface-hover text-text-secondary">
                {t('inactiveBadge')}
              </span>
            ) : null}
            {isOutOfStock ? (
              <span className="px-2 py-0.5 rounded text-xs font-medium bg-red-500/15 text-red-500">
                {t('outOfStock')}
              </span>
            ) : isLowStock ? (
              <span className="px-2 py-0.5 rounded text-xs font-medium bg-warning-muted text-warning">
                {t('lowStockBadge')}
              </span>
            ) : null}
          </div>
        ) : (
          <div
            className={cn(
              'absolute bottom-2 right-2 px-2 py-0.5 rounded text-xs font-medium',
              busy ? 'bg-warning text-white' : 'bg-accent text-white',
            )}
          >
            {busy
              ? tTools('by', { name: active.worker.user.name })
              : tTools('free')}
          </div>
        )}
      </div>
      <div className="p-3">
        <p className="text-text-primary font-medium text-sm line-clamp-2">{tool.name}</p>
        {tool.brand ? (
          <p className="text-text-secondary text-xs mt-0.5">{tool.brand}</p>
        ) : null}
        <p className="text-text-secondary text-xs mt-1">{tool.category.name}</p>
        {mode === 'store' ? (
          <div className="mt-2 flex items-center justify-between gap-2 text-xs">
            <span className="font-semibold text-text-primary">{price}</span>
            <span className="text-text-secondary">
              {t('stockLabel')}: {stock}
            </span>
          </div>
        ) : null}
      </div>
    </Link>
  )
}
