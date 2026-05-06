'use client'

import Image from 'next/image'
import { Link } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import type { Tool } from '@/lib/queries/useTools'
import { cn } from '@/lib/utils/cn'
import { shouldOptimizeRemoteImage } from '@/lib/utils/remoteImage'

export function ToolCard({ tool }: { tool: Tool }) {
  const t = useTranslations('toolsPage')
  const active = tool.checkouts?.[0]
  const busy = !!active

  return (
    <Link
      href={`/tools/${tool.id}`}
      className={cn(
        'block rounded-xl border border-divider bg-surface/50 overflow-hidden',
        'hover:border-accent/40 transition-colors',
      )}
    >
      <div className="aspect-[4/3] relative bg-primary">
        {tool.imageUrl ? (
          <Image
            src={tool.imageUrl}
            alt=""
            fill
            className="object-cover"
            sizes="(max-width: 768px) 100vw, 280px"
            unoptimized={!shouldOptimizeRemoteImage(tool.imageUrl)}
          />
        ) : (
          <div className="absolute inset-0 flex items-center justify-center text-text-secondary text-sm">
            —
          </div>
        )}
        <div
          className={cn(
            'absolute bottom-2 right-2 px-2 py-0.5 rounded text-xs font-medium',
            busy ? 'bg-warning/90 text-primary' : 'bg-accent/90 text-primary',
          )}
        >
          {busy
            ? t('by', { name: active.worker.user.name })
            : t('free')}
        </div>
      </div>
      <div className="p-3">
        <p className="text-white font-medium text-sm line-clamp-2">{tool.name}</p>
        <p className="text-text-secondary text-xs mt-1">{tool.category.name}</p>
      </div>
    </Link>
  )
}
