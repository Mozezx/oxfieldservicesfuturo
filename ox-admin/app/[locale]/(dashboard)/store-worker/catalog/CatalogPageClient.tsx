'use client'

import { useEffect, useMemo, useState } from 'react'
import { useSearchParams } from 'next/navigation'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { Link } from '@/i18n/navigation'
import { Header } from '@/components/layout/Header'
import { Card } from '@/components/ui/Card'
import { ToolCard } from '@/components/features/tools/ToolCard'
import { ToolCategoriesManager } from '@/components/features/tools/ToolCategoriesManager'
import { NewToolModal } from '@/components/features/tools/NewToolModal'
import { Skeleton } from '@/components/ui/Skeleton'
import { useTools, useToolCategories } from '@/lib/queries/useTools'
import { Plus, Tags, Package, Layers, Search, AlertTriangle } from 'lucide-react'

export function CatalogPageFallback() {
  const t = useTranslations('storeWorkerPage')
  return (
    <>
      <Header title={t('catalogTitle')} />
      <div className="px-4 py-6 sm:px-6 lg:px-8">
        <p className="text-sm text-text-secondary">{t('catalogTitle')}</p>
      </div>
    </>
  )
}

export function CatalogPageClient() {
  const t = useTranslations('storeWorkerPage')
  const tTools = useTranslations('toolsPage')
  const searchParams = useSearchParams()
  const router = useRouter()
  const [categoryId, setCategoryId] = useState('')
  const [search, setSearch] = useState('')
  const [activeOnly, setActiveOnly] = useState(true)
  const [newToolOpen, setNewToolOpen] = useState(false)

  const { data: categories } = useToolCategories()
  const { data: tools, isLoading } = useTools({
    categoryId: categoryId || undefined,
    search: search || undefined,
    active: activeOnly ? true : undefined,
  })

  const filtered = useMemo(() => tools ?? [], [tools])

  useEffect(() => {
    if (searchParams.get('newProduct') === '1') {
      setNewToolOpen(true)
      router.replace('/store-worker/catalog', { scroll: false })
    }
  }, [searchParams, router])

  const totalProducts = tools?.length ?? 0
  const inStockCount = tools?.filter((x) => (x.stock ?? 0) > 0).length ?? 0
  const lowStockCount =
    tools?.filter((x) => {
      const s = x.stock ?? 0
      return s > 0 && s <= 5
    }).length ?? 0
  const categoryCount = categories?.length ?? 0

  return (
    <>
      <Header title={t('catalogTitle')} />
      <div className="w-full space-y-6 px-4 py-6 sm:px-6 lg:px-8">
        <div className="rounded-xl bg-sidebar-bg px-6 py-5 flex items-center justify-between">
          <div>
            <h1 className="text-xl font-bold text-white">{t('catalogTitle')}</h1>
            <p className="text-sidebar-text text-sm mt-0.5">{t('catalogSubtitle')}</p>
          </div>
          <div className="flex gap-2">
            <button
              type="button"
              onClick={() => setNewToolOpen(true)}
              className="inline-flex items-center gap-2 rounded-lg bg-accent px-4 py-2 text-sm font-semibold text-white hover:bg-accent-hover transition-colors shadow-sm"
            >
              <Plus className="h-4 w-4 shrink-0" />
              {t('addProduct')}
            </button>
            <Link
              href="/tools/categories"
              className="inline-flex items-center gap-2 rounded-lg border border-sidebar-border px-4 py-2 text-sm text-sidebar-text hover:bg-sidebar-hover hover:text-white transition-colors"
            >
              <Tags className="h-4 w-4 shrink-0" />
              {tTools('categories')}
            </Link>
          </div>
        </div>

        <div className="grid grid-cols-3 gap-4">
          <Card className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-lg bg-accent/10 flex items-center justify-center shrink-0">
              <Package className="w-5 h-5 text-accent" />
            </div>
            <div>
              {isLoading ? (
                <Skeleton className="h-6 w-12 mb-1" />
              ) : (
                <p className="text-2xl font-bold text-text-primary">{totalProducts}</p>
              )}
              <p className="text-xs text-text-secondary">{t('statProducts')}</p>
            </div>
          </Card>
          <Card className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-lg bg-success-muted flex items-center justify-center shrink-0">
              <Layers className="w-5 h-5 text-success" />
            </div>
            <div>
              {isLoading ? (
                <Skeleton className="h-6 w-12 mb-1" />
              ) : (
                <p className="text-2xl font-bold text-success">{inStockCount}</p>
              )}
              <p className="text-xs text-text-secondary">{t('statInStock')}</p>
            </div>
          </Card>
          <Card className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-lg bg-warning-muted flex items-center justify-center shrink-0">
              <AlertTriangle className="w-5 h-5 text-warning" />
            </div>
            <div>
              {isLoading ? (
                <Skeleton className="h-6 w-12 mb-1" />
              ) : (
                <p className="text-2xl font-bold text-warning">{lowStockCount}</p>
              )}
              <p className="text-xs text-text-secondary">{t('statLowStock')}</p>
            </div>
          </Card>
        </div>

        <div className="grid gap-8 xl:grid-cols-[1fr_minmax(260px,360px)] xl:items-start xl:gap-8">
          <div className="min-w-0 space-y-6">
            <section className="flex flex-wrap items-center gap-3">
              <div className="relative flex-1 min-w-[180px] max-w-xs">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-disabled" />
                <input
                  type="text"
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  placeholder={t('searchProducts')}
                  className="w-full bg-surface border border-border rounded-input pl-9 pr-3 py-2 text-sm text-text-primary placeholder:text-text-disabled focus:outline-none focus:border-accent"
                />
              </div>
              <select
                value={categoryId}
                onChange={(e) => setCategoryId(e.target.value)}
                className="rounded-lg border border-border bg-surface px-3 py-2 text-sm text-text-primary focus:border-accent focus:outline-none"
              >
                <option value="">{tTools('allCategories')}</option>
                {categories?.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
              <label className="flex cursor-pointer items-center gap-2 text-sm text-text-secondary select-none">
                <input
                  type="checkbox"
                  checked={activeOnly}
                  onChange={(e) => setActiveOnly(e.target.checked)}
                  className="accent-accent"
                />
                {activeOnly ? t('filterActive') : t('filterInactive')}
              </label>
            </section>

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
                  <p className="text-text-secondary text-sm">{t('emptyCatalog')}</p>
                </div>
              </Card>
            ) : (
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 2xl:grid-cols-3">
                {filtered.map((tool) => (
                  <ToolCard key={tool.id} tool={tool} mode="store" />
                ))}
              </div>
            )}
          </div>

          <aside className="min-w-0 xl:sticky xl:top-6 xl:max-h-[calc(100vh-6rem)] xl:overflow-y-auto">
            <Card>
              <div className="flex flex-wrap items-end justify-between gap-2 mb-4">
                <div>
                  <h2 className="font-semibold text-text-primary">{tTools('categoriesTitle')}</h2>
                  <p className="text-xs text-text-secondary">{tTools('categoriesSubtitle')}</p>
                </div>
                <Link href="/tools/categories" className="text-xs text-accent hover:underline">
                  {tTools('categoriesFullPage')}
                </Link>
              </div>
              <ToolCategoriesManager />
            </Card>
          </aside>
        </div>
      </div>

      <NewToolModal
        isOpen={newToolOpen}
        onClose={() => setNewToolOpen(false)}
        mode="store"
        detailPathPrefix="/store-worker/catalog"
      />
    </>
  )
}
