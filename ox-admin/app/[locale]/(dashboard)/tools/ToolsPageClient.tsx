'use client'

import { useEffect, useMemo, useState } from 'react'
import { useSearchParams } from 'next/navigation'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { ToolCard } from '@/components/features/tools/ToolCard'
import { ToolCheckoutTable } from '@/components/features/tools/ToolCheckoutTable'
import { ToolCategoriesManager } from '@/components/features/tools/ToolCategoriesManager'
import { NewToolModal } from '@/components/features/tools/NewToolModal'
import { Skeleton } from '@/components/ui/Skeleton'
import {
  useTools,
  useToolCategories,
  useToolCheckouts,
  useConfirmReturnCheckout,
  useForceReturnCheckout,
} from '@/lib/queries/useTools'
import { Hammer, Plus, Tags, Package, AlertTriangle, Layers, Search } from 'lucide-react'

export function ToolsPageFallback() {
  const t = useTranslations('toolsPage')
  return (
    <>
      <Header title={t('title')} />
      <div className="px-4 py-6 sm:px-6 lg:px-8">
        <p className="text-sm text-text-secondary">{t('loading')}</p>
      </div>
    </>
  )
}

export function ToolsPageClient() {
  const t = useTranslations('toolsPage')
  const searchParams = useSearchParams()
  const router = useRouter()
  const [categoryId, setCategoryId] = useState<string>('')
  const [search, setSearch] = useState('')
  const [inUseOnly, setInUseOnly] = useState(false)
  const [newToolOpen, setNewToolOpen] = useState(false)

  const { data: categories } = useToolCategories()
  const { data: tools, isLoading } = useTools(
    categoryId ? { categoryId } : undefined,
  )
  const { data: checkouts, isLoading: loadingCo } = useToolCheckouts()
  const confirmReturn = useConfirmReturnCheckout()
  const forceReturn = useForceReturnCheckout()

  const filtered = useMemo(() => {
    if (!tools) return []
    return tools.filter((x) => {
      if (inUseOnly && (x.checkouts?.length ?? 0) === 0) return false
      if (search && !x.name.toLowerCase().includes(search.toLowerCase())) return false
      return true
    })
  }, [tools, inUseOnly, search])

  useEffect(() => {
    if (searchParams.get('newTool') === '1') {
      setNewToolOpen(true)
      router.replace('/tools', { scroll: false })
    }
  }, [searchParams, router])

  const totalTools = tools?.length ?? 0
  const inUseCount = checkouts?.length ?? 0
  const categoryCount = categories?.length ?? 0

  return (
    <>
      <Header title={t('title')} />
      <div className="w-full space-y-6 px-4 py-6 sm:px-6 lg:px-8">

        {/* Hero bar */}
        <div className="rounded-xl bg-sidebar-bg px-6 py-5 flex items-center justify-between">
          <div>
            <h1 className="text-xl font-bold text-white">{t('pageTitle')}</h1>
            <p className="text-sidebar-text text-sm mt-0.5">{t('subtitle')}</p>
          </div>
          <div className="flex gap-2">
            <button
              type="button"
              onClick={() => setNewToolOpen(true)}
              className="inline-flex items-center gap-2 rounded-lg bg-accent px-4 py-2 text-sm font-semibold text-white hover:bg-accent-hover transition-colors shadow-sm"
            >
              <Plus className="h-4 w-4 shrink-0" />
              {t('newTool')}
            </button>
            <Link
              href="/tools/categories"
              className="inline-flex items-center gap-2 rounded-lg border border-sidebar-border px-4 py-2 text-sm text-sidebar-text hover:bg-sidebar-hover hover:text-white transition-colors"
            >
              <Tags className="h-4 w-4 shrink-0" />
              {t('categories')}
            </Link>
          </div>
        </div>

        {/* KPI stats */}
        <div className="grid grid-cols-3 gap-4">
          <Card className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-lg bg-accent/10 flex items-center justify-center shrink-0">
              <Package className="w-5 h-5 text-accent" />
            </div>
            <div>
              {isLoading ? (
                <Skeleton className="h-6 w-12 mb-1" />
              ) : (
                <p className="text-2xl font-bold text-text-primary">{totalTools}</p>
              )}
              <p className="text-xs text-text-secondary">{t('statTotal')}</p>
            </div>
          </Card>
          <Card className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-lg bg-warning-muted flex items-center justify-center shrink-0">
              <AlertTriangle className="w-5 h-5 text-warning" />
            </div>
            <div>
              {loadingCo ? (
                <Skeleton className="h-6 w-12 mb-1" />
              ) : (
                <p className="text-2xl font-bold text-warning">{inUseCount}</p>
              )}
              <p className="text-xs text-text-secondary">{t('statInUse')}</p>
            </div>
          </Card>
          <Card className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-lg bg-success-muted flex items-center justify-center shrink-0">
              <Layers className="w-5 h-5 text-success" />
            </div>
            <div>
              <p className="text-2xl font-bold text-text-primary">{categoryCount}</p>
              <p className="text-xs text-text-secondary">{t('statCategories')}</p>
            </div>
          </Card>
        </div>

        <div className="grid gap-8 xl:grid-cols-[1fr_minmax(260px,360px)] xl:items-start xl:gap-8">
          <div className="min-w-0 space-y-6">

            {/* Active checkouts */}
            <section>
              <div className="flex items-center gap-2 mb-3">
                <Hammer className="h-4 w-4 text-warning shrink-0" />
                <h2 className="font-semibold text-text-primary">{t('activeCheckouts')}</h2>
                {inUseCount > 0 && (
                  <span className="text-xs bg-warning-muted text-warning px-2 py-0.5 rounded-full font-medium">
                    {inUseCount}
                  </span>
                )}
              </div>
              <ToolCheckoutTable
                rows={checkouts}
                isLoading={loadingCo}
                onConfirmReturn={(id) => confirmReturn.mutate(id)}
                confirmPending={confirmReturn.isPending}
                onForceReturn={(id) => forceReturn.mutate(id)}
                forcePending={forceReturn.isPending}
              />
            </section>

            {/* Filter bar */}
            <section className="flex flex-wrap items-center gap-3">
              <div className="relative flex-1 min-w-[180px] max-w-xs">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-disabled" />
                <input
                  type="text"
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  placeholder={t('searchTools')}
                  className="w-full bg-surface border border-border rounded-input pl-9 pr-3 py-2 text-sm text-text-primary placeholder:text-text-disabled focus:outline-none focus:border-accent"
                />
              </div>
              <select
                value={categoryId}
                onChange={(e) => setCategoryId(e.target.value)}
                className="rounded-lg border border-border bg-surface px-3 py-2 text-sm text-text-primary focus:border-accent focus:outline-none"
              >
                <option value="">{t('allCategories')}</option>
                {categories?.map((c) => (
                  <option key={c.id} value={c.id}>{c.name}</option>
                ))}
              </select>
              <label className="flex cursor-pointer items-center gap-2 text-sm text-text-secondary select-none">
                <input
                  type="checkbox"
                  checked={inUseOnly}
                  onChange={(e) => setInUseOnly(e.target.checked)}
                  className="accent-accent"
                />
                {t('filterInUse')}
              </label>
            </section>

            {/* Tool grid */}
            {isLoading ? (
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 2xl:grid-cols-3">
                {[1, 2, 3, 4, 5, 6].map((i) => (
                  <Skeleton key={i} className="h-52 rounded-xl" />
                ))}
              </div>
            ) : filtered.length === 0 ? (
              <Card>
                <div className="py-12 text-center">
                  <Package className="w-10 h-10 text-text-disabled mx-auto mb-3" />
                  <p className="text-text-secondary text-sm">{t('empty')}</p>
                </div>
              </Card>
            ) : (
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 2xl:grid-cols-3">
                {filtered.map((tool) => (
                  <ToolCard key={tool.id} tool={tool} />
                ))}
              </div>
            )}
          </div>

          {/* Sidebar: categories manager */}
          <aside
            id="tool-categories"
            className="min-w-0 xl:sticky xl:top-6 xl:max-h-[calc(100vh-6rem)] xl:overflow-y-auto"
          >
            <Card>
              <div className="flex flex-wrap items-end justify-between gap-2 mb-4">
                <div>
                  <h2 className="font-semibold text-text-primary">{t('categoriesTitle')}</h2>
                  <p className="text-xs text-text-secondary">{t('categoriesSubtitle')}</p>
                </div>
                <Link href="/tools/categories" className="text-xs text-accent hover:underline">
                  {t('categoriesFullPage')}
                </Link>
              </div>
              <ToolCategoriesManager />
            </Card>
          </aside>
        </div>
      </div>

      <NewToolModal isOpen={newToolOpen} onClose={() => setNewToolOpen(false)} />
    </>
  )
}
