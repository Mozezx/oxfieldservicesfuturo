'use client'

import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import type { Tool } from '@/lib/queries/useTools'
import { cn } from '@/lib/utils/cn'
import { ToolCatalogImage } from '@/components/features/tools/ToolCatalogImage'

export function ToolCard({ tool }: { tool: Tool }) {
  const t = useTranslations('toolsPage')
  const active = tool.checkouts?.[0]
  const busy = !!active

  return (
    <Link
      href={`/tools/${tool.id}`}
      className={cn(
        'block rounded-xl border border-border bg-surface overflow-hidden shadow-sm',
        'hover:border-accent/40 transition-colors',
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
        <div
          className={cn(
            'absolute bottom-2 right-2 px-2 py-0.5 rounded text-xs font-medium',
            busy ? 'bg-warning text-white' : 'bg-accent text-white',
          )}
        >
          {busy
            ? t('by', { name: active.worker.user.name })
            : t('free')}
        </div>
      </div>
      <div className="p-3">
        <p className="text-text-primary font-medium text-sm line-clamp-2">{tool.name}</p>
        <p className="text-text-secondary text-xs mt-1">{tool.category.name}</p>
      </div>
    </Link>
  )
}
