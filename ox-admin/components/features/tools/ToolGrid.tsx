'use client'

import { PackageSearch } from 'lucide-react'
import { Skeleton } from '@/components/ui/Skeleton'
import { ToolCard } from '@/components/features/tools/ToolCard'
import type { Tool } from '@/lib/queries/useTools'

type Props = {
  tools: Tool[]
  isLoading: boolean
  mode?: 'checkout' | 'store'
  emptyText: string
}

export function ToolGrid({ tools, isLoading, mode = 'checkout', emptyText }: Props) {
  if (isLoading) {
    return (
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4">
        {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
          <Skeleton key={i} className="h-60 rounded-card" />
        ))}
      </div>
    )
  }

  if (tools.length === 0) {
    return (
      <div className="flex flex-col items-center justify-center rounded-card border border-dashed border-border bg-surface px-6 py-16 text-center">
        <div className="mb-4 flex h-14 w-14 items-center justify-center rounded-2xl bg-surface-hover text-text-disabled">
          <PackageSearch className="h-7 w-7" />
        </div>
        <p className="max-w-xs text-sm text-text-secondary">{emptyText}</p>
      </div>
    )
  }

  return (
    <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4">
      {tools.map((tool, i) => (
        <ToolCard key={tool.id} tool={tool} mode={mode} index={i} />
      ))}
    </div>
  )
}
