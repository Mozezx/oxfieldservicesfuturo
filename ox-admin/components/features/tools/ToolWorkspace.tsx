'use client'

import { useState, type ReactNode } from 'react'
import { useTranslations } from 'next-intl'
import type { LucideIcon } from 'lucide-react'
import { Plus, Tags, Search } from 'lucide-react'
import { Header } from '@/components/layout/Header'
import { Skeleton } from '@/components/ui/Skeleton'
import { CategoriesDrawer } from '@/components/features/tools/CategoriesDrawer'
import type { ToolCategory } from '@/lib/queries/useTools'
import { cn } from '@/lib/utils/cn'

export type WorkspaceMetricTone = 'default' | 'accent' | 'success' | 'warning' | 'error'

export type WorkspaceMetric = {
  icon: LucideIcon
  label: string
  value: ReactNode
  tone?: WorkspaceMetricTone
  loading?: boolean
}

const toneText: Record<WorkspaceMetricTone, string> = {
  default: 'text-text-primary',
  accent: 'text-accent',
  success: 'text-success',
  warning: 'text-warning',
  error: 'text-error',
}

const toneIcon: Record<WorkspaceMetricTone, string> = {
  default: 'bg-surface-hover text-text-secondary',
  accent: 'bg-accent/10 text-accent',
  success: 'bg-success-muted text-success',
  warning: 'bg-warning-muted text-warning',
  error: 'bg-error-muted text-error',
}

type Props = {
  /** Título do topbar global. */
  headerTitle: string
  icon: LucideIcon
  title: string
  subtitle: string
  primaryActionLabel: string
  onPrimaryAction: () => void
  metrics: WorkspaceMetric[]
  // filtros
  search: string
  onSearchChange: (v: string) => void
  searchPlaceholder: string
  categoryId: string
  onCategoryChange: (v: string) => void
  categories: ToolCategory[] | undefined
  allCategoriesLabel: string
  /** Filtro extra à direita da toolbar (toggle "em uso"/"ativos"). */
  extraFilter?: ReactNode
  /** Seção antes do grid (ex.: checkouts ativos na página de inventário). */
  beforeGrid?: ReactNode
  /** Grid de cards. */
  children: ReactNode
}

export function ToolWorkspace({
  headerTitle,
  icon: Icon,
  title,
  subtitle,
  primaryActionLabel,
  onPrimaryAction,
  metrics,
  search,
  onSearchChange,
  searchPlaceholder,
  categoryId,
  onCategoryChange,
  categories,
  allCategoriesLabel,
  extraFilter,
  beforeGrid,
  children,
}: Props) {
  const t = useTranslations('toolsPage')
  const [catsOpen, setCatsOpen] = useState(false)

  return (
    <>
      <Header title={headerTitle} />
      <div className="w-full space-y-5 px-4 py-6 sm:px-6 lg:px-8">
        {/* Hero + metric strip */}
        <section className="overflow-hidden rounded-card border border-border bg-surface shadow-sm">
          {/* accent top rail */}
          <div className="h-1 w-full bg-gradient-to-r from-accent via-accent/60 to-transparent" />
          <div className="flex flex-wrap items-start justify-between gap-4 p-5">
            <div className="flex items-start gap-3.5">
              <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-accent/10 text-accent ring-1 ring-inset ring-accent/15">
                <Icon className="h-5 w-5" />
              </div>
              <div className="min-w-0">
                <h1 className="text-lg font-bold tracking-tight text-text-primary">{title}</h1>
                <p className="mt-0.5 text-sm text-text-secondary">{subtitle}</p>
              </div>
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <button
                type="button"
                onClick={() => setCatsOpen(true)}
                className="inline-flex items-center gap-2 rounded-btn border border-border bg-surface px-3.5 py-2 text-sm font-medium text-text-primary transition-colors hover:bg-surface-hover"
              >
                <Tags className="h-4 w-4 shrink-0" />
                {t('categories')}
              </button>
              <button
                type="button"
                onClick={onPrimaryAction}
                className="inline-flex items-center gap-2 rounded-btn bg-accent px-4 py-2 text-sm font-semibold text-white shadow-sm transition-colors hover:bg-accent-hover focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/50"
              >
                <Plus className="h-4 w-4 shrink-0" />
                {primaryActionLabel}
              </button>
            </div>
          </div>

          {/* Metric strip */}
          <div className="grid grid-cols-3 divide-x divide-border border-t border-border">
            {metrics.map((m) => {
              const tone = m.tone ?? 'default'
              const MetricIcon = m.icon
              return (
                <div key={m.label} className="flex items-center gap-3 px-4 py-3.5 sm:px-5">
                  <div
                    className={cn(
                      'hidden h-9 w-9 shrink-0 items-center justify-center rounded-lg sm:flex',
                      toneIcon[tone],
                    )}
                  >
                    <MetricIcon className="h-4 w-4" />
                  </div>
                  <div className="min-w-0">
                    {m.loading ? (
                      <Skeleton className="mb-1 h-6 w-10" />
                    ) : (
                      <p className={cn('text-xl font-bold leading-none tabular-nums sm:text-2xl', toneText[tone])}>
                        {m.value}
                      </p>
                    )}
                    <p className="mt-1 truncate text-[11px] font-medium uppercase tracking-wide text-text-secondary">
                      {m.label}
                    </p>
                  </div>
                </div>
              )
            })}
          </div>
        </section>

        {beforeGrid}

        {/* Filter toolbar */}
        <div className="flex flex-wrap items-center gap-3">
          <div className="relative min-w-[200px] flex-1 sm:max-w-xs">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-text-disabled" />
            <input
              type="text"
              value={search}
              onChange={(e) => onSearchChange(e.target.value)}
              placeholder={searchPlaceholder}
              className="w-full rounded-input border border-border bg-surface py-2.5 pl-9 pr-3 text-sm text-text-primary placeholder:text-text-disabled focus:border-accent focus:outline-none focus:ring-1 focus:ring-accent/30"
            />
          </div>
          <select
            value={categoryId}
            onChange={(e) => onCategoryChange(e.target.value)}
            className="rounded-input border border-border bg-surface px-3 py-2.5 text-sm text-text-primary focus:border-accent focus:outline-none focus:ring-1 focus:ring-accent/30"
          >
            <option value="">{allCategoriesLabel}</option>
            {categories?.map((c) => (
              <option key={c.id} value={c.id}>
                {c.name}
              </option>
            ))}
          </select>
          {extraFilter ? <div className="ml-auto">{extraFilter}</div> : null}
        </div>

        {children}
      </div>

      <CategoriesDrawer isOpen={catsOpen} onClose={() => setCatsOpen(false)} />
    </>
  )
}
