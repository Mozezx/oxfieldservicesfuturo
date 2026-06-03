'use client'

import { useEffect, useMemo, useState } from 'react'
import { useSearchParams } from 'next/navigation'
import { useRouter } from '@/i18n/navigation'
import { useTranslations } from 'next-intl'
import { Header } from '@/components/layout/Header'
import { NewToolModal } from '@/components/features/tools/NewToolModal'
import { ToolWorkspace, type WorkspaceMetric } from '@/components/features/tools/ToolWorkspace'
import { ToolGrid } from '@/components/features/tools/ToolGrid'
import { useTools, useToolCategories } from '@/lib/queries/useTools'
import { Package, Layers, AlertTriangle, Store } from 'lucide-react'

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

  const metrics: WorkspaceMetric[] = [
    { icon: Package, label: t('statProducts'), value: totalProducts, tone: 'accent', loading: isLoading },
    { icon: Layers, label: t('statInStock'), value: inStockCount, tone: 'success', loading: isLoading },
    { icon: AlertTriangle, label: t('statLowStock'), value: lowStockCount, tone: 'warning', loading: isLoading },
  ]

  return (
    <>
      <ToolWorkspace
        headerTitle={t('catalogTitle')}
        icon={Store}
        title={t('catalogTitle')}
        subtitle={t('catalogSubtitle')}
        primaryActionLabel={t('addProduct')}
        onPrimaryAction={() => setNewToolOpen(true)}
        metrics={metrics}
        search={search}
        onSearchChange={setSearch}
        searchPlaceholder={t('searchProducts')}
        categoryId={categoryId}
        onCategoryChange={setCategoryId}
        categories={categories}
        allCategoriesLabel={tTools('allCategories')}
        extraFilter={
          <label className="flex cursor-pointer select-none items-center gap-2 text-sm text-text-secondary">
            <input
              type="checkbox"
              checked={activeOnly}
              onChange={(e) => setActiveOnly(e.target.checked)}
              className="accent-accent"
            />
            {activeOnly ? t('filterActive') : t('filterInactive')}
          </label>
        }
      >
        <ToolGrid tools={filtered} isLoading={isLoading} mode="store" emptyText={t('emptyCatalog')} />
      </ToolWorkspace>

      <NewToolModal
        isOpen={newToolOpen}
        onClose={() => setNewToolOpen(false)}
        mode="store"
        detailPathPrefix="/store-worker/catalog"
      />
    </>
  )
}
